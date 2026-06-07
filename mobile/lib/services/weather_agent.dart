import 'dart:convert';

import '../models/agent_message.dart';
import '../models/agent_settings.dart';
import '../models/agent_tool_result.dart';
import '../models/open_meteo_models.dart';
import 'agent_settings_store.dart';
import 'llm_client.dart';
import 'open_meteo_client.dart';

class WeatherAgentRunResult {
  const WeatherAgentRunResult({required this.messages});

  final List<AgentMessage> messages;
}

class WeatherAgent {
  WeatherAgent({
    OpenMeteoClient? meteo,
    LlmClient? llm,
  })  : _meteo = meteo ?? OpenMeteoClient(),
        _llm = llm ?? LlmClient();

  final OpenMeteoClient _meteo;
  final LlmClient _llm;

  int _seq = 0;
  String _nextId() => 'm${DateTime.now().microsecondsSinceEpoch}_${_seq++}';

  Future<WeatherAgentRunResult> run({
    required String userText,
    required bool english,
    List<AgentMessage> history = const [],
  }) async {
    final settings = await AgentSettingsStore.instance.load();
    if (settings.hasApiKey) {
      return _runWithLlm(userText: userText, english: english, settings: settings, history: history);
    }
    return _runLocalFallback(userText: userText, english: english);
  }

  Future<WeatherAgentRunResult> _runLocalFallback({
    required String userText,
    required bool english,
  }) async {
    final out = <AgentMessage>[
      AgentMessage(id: _nextId(), kind: AgentMessageKind.user, text: userText),
    ];

    try {
      final intent = _parseLocalIntent(userText, english: english);
      if (intent == null) {
        out.add(
          AgentMessage(
            id: _nextId(),
            kind: AgentMessageKind.output,
            text: english
                ? 'I can answer weather, air quality, and short forecasts. Try: "How is the air quality in Beijing?"'
                : '我可以回答天气、空气质量和短期预报。试试：「北京空气质量怎么样？」',
          ),
        );
        return WeatherAgentRunResult(messages: out);
      }

      final observation = await _executeTool(
        intent.toolName,
        intent.args,
        english: english,
        userText: userText,
      );

      out.add(_messageFromObservations(summaryText: '', observations: [observation], userText: userText));
      return WeatherAgentRunResult(messages: out);
    } catch (e) {
      out.add(AgentMessage(id: _nextId(), kind: AgentMessageKind.error, text: e.toString()));
      return WeatherAgentRunResult(messages: out);
    }
  }

  Future<WeatherAgentRunResult> _runWithLlm({
    required String userText,
    required bool english,
    required AgentSettings settings,
    required List<AgentMessage> history,
  }) async {
    final out = <AgentMessage>[
      AgentMessage(id: _nextId(), kind: AgentMessageKind.user, text: userText),
    ];

    final llmMessages = <Map<String, dynamic>>[
      {'role': 'system', 'content': agentSystemPrompt(english: english)},
      for (final item in history.where((m) => m.kind == AgentMessageKind.user || m.kind == AgentMessageKind.output))
        {
          'role': item.kind == AgentMessageKind.user ? 'user' : 'assistant',
          'content': _historyText(item),
        },
      {'role': 'user', 'content': userText},
    ];

    final observations = <ToolObservation>[];

    try {
      var turn = await _llm.chat(
        settings: settings,
        messages: llmMessages,
        tools: agentToolDefinitions,
      );

      var guard = 0;
      while (turn.toolCalls.isNotEmpty && guard < 4) {
        guard += 1;
        llmMessages.add({
          'role': 'assistant',
          'content': turn.content,
          'tool_calls': turn.toolCalls
              .map(
                (t) => {
                  'id': t.id,
                  'type': 'function',
                  'function': {
                    'name': t.name,
                    'arguments': jsonEncode(t.arguments),
                  },
                },
              )
              .toList(),
        });

        for (final call in turn.toolCalls) {
          final observation = await _executeTool(call.name, call.arguments, english: english, userText: userText);
          observations.add(observation);
          llmMessages.add({
            'role': 'tool',
            'tool_call_id': call.id,
            'content': observation.text,
          });
        }

        turn = await _llm.chat(
          settings: settings,
          messages: llmMessages,
          tools: agentToolDefinitions,
        );
      }

      final answer = (turn.content ?? '').trim();
      if (observations.isNotEmpty) {
        out.add(
          _messageFromObservations(
            summaryText: answer,
            observations: observations,
            userText: userText,
          ),
        );
      } else {
        out.add(
          AgentMessage(
            id: _nextId(),
            kind: AgentMessageKind.output,
            text: answer.isEmpty ? (english ? 'No answer generated.' : '未生成回答。') : answer,
          ),
        );
      }
      return WeatherAgentRunResult(messages: out);
    } catch (e) {
      out.add(AgentMessage(id: _nextId(), kind: AgentMessageKind.error, text: e.toString()));
      return WeatherAgentRunResult(messages: out);
    }
  }

  AgentMessage _messageFromObservations({
    required String summaryText,
    required List<ToolObservation> observations,
    required String userText,
  }) {
    CurrentWeatherSnapshot? currentWeather;
    DailyForecastSnapshot? dailyForecast;
    HourlyForecastSnapshot? hourlyForecast;
    AirQualitySnapshot? airQuality;
    AirQualityForecastSnapshot? airQualityForecast;

    for (final o in observations) {
      if (o.currentWeather != null) currentWeather = o.currentWeather;
      if (o.dailyForecast != null) dailyForecast = o.dailyForecast;
      if (o.hourlyForecast != null) hourlyForecast = o.hourlyForecast;
      if (o.airQuality != null) airQuality = o.airQuality;
      if (o.airQualityForecast != null) airQualityForecast = o.airQualityForecast;
    }

    if (_isAirQualityQuery(userText)) {
      currentWeather = null;
      dailyForecast = null;
      hourlyForecast = null;
    }

    return AgentMessage(
      id: _nextId(),
      kind: AgentMessageKind.output,
      text: summaryText,
      currentWeather: currentWeather,
      dailyForecast: dailyForecast,
      hourlyForecast: hourlyForecast,
      airQuality: airQuality,
      airQualityForecast: airQualityForecast,
    );
  }

  String _historyText(AgentMessage item) {
    if (item.text.trim().isNotEmpty) return item.text;
    if (item.currentWeather != null) {
      return OpenMeteoClient.formatCurrent(item.currentWeather!, english: false);
    }
    if (item.airQuality != null) {
      return OpenMeteoClient.formatAirQuality(item.airQuality!, english: false);
    }
    if (item.dailyForecast != null) {
      return OpenMeteoClient.formatDaily(item.dailyForecast!, english: false);
    }
    return item.text;
  }

  Future<ToolObservation> _executeTool(
    String name,
    Map<String, dynamic> args, {
    required bool english,
    String userText = '',
  }) async {
    switch (name) {
      case 'get_current_weather':
        final city = args['city']?.toString().trim() ?? '';
        if (city.isEmpty) throw StateError('Missing city');
        final wx = await _meteo.fetchCurrentWeather(city, language: english ? 'en' : 'zh');
        final text = OpenMeteoClient.formatCurrent(wx, english: english);
        return ToolObservation(text: text, currentWeather: wx);
      case 'get_daily_forecast':
        final city = args['city']?.toString().trim() ?? '';
        if (city.isEmpty) throw StateError('Missing city');
        final days = _resolveForecastDays((args['days'] as num?)?.round() ?? 3);
        final forecast = await _meteo.fetchDailyForecast(city, days: days, language: english ? 'en' : 'zh');
        HourlyForecastSnapshot? hourly;
        try {
          hourly = await _meteo.fetchHourlyForecast(
            city,
            days: days,
            language: english ? 'en' : 'zh',
            location: forecast.location,
          );
        } catch (_) {
          hourly = null;
        }
        final text = OpenMeteoClient.formatDaily(forecast, english: english);
        return ToolObservation(text: text, dailyForecast: forecast, hourlyForecast: hourly);
      case 'get_air_quality':
        final city = args['city']?.toString().trim() ?? '';
        if (city.isEmpty) throw StateError('Missing city');
        final fromText = _extractAirQualityDays(userText);
        final fromArgs = (args['days'] as num?)?.round() ?? fromText;
        final days = _resolveAirQualityDays(fromText > fromArgs ? fromText : fromArgs);
        final focusDay = _resolveAirQualityFocusDay(
          days: days,
          requested: (args['focus_day'] as num?)?.round(),
          userText: userText,
        );
        var forecast = await _meteo.fetchAirQualityForecast(
          city,
          days: days,
          language: english ? 'en' : 'zh',
        );
        forecast = forecast.trimmedToDays(days, focusDayIndex: focusDay);
        final text = OpenMeteoClient.formatAirQualityForecast(forecast, english: english);
        return ToolObservation(
          text: text,
          airQuality: forecast.current,
          airQualityForecast: forecast,
        );
      case 'get_current_time':
        final now = DateTime.now();
        final text = english
            ? 'Local time: ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
                '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}'
            : '当前本地时间：${now.year}年${now.month}月${now.day}日 '
                '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        return ToolObservation(text: text);
      default:
        throw StateError('Unknown tool: $name');
    }
  }

  _LocalIntent? _parseLocalIntent(String userText, {required bool english}) {
    final text = userText.trim();
    if (text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower.contains('time') && (lower.contains('now') || text.contains('几点') || text.contains('时间'))) {
      return _LocalIntent('get_current_time', {});
    }

    final wantsAirQuality = text.contains('空气质量') ||
        text.contains('雾霾') ||
        text.contains('PM2.5') ||
        text.contains('pm2.5') ||
        text.contains('AQI') ||
        text.contains('aqi') ||
        lower.contains('air quality') ||
        lower.contains('pollution');

    final wantsForecast = !wantsAirQuality &&
        (text.contains('明天') ||
            text.contains('后天') ||
            text.contains('未来') ||
            text.contains('周末') ||
            lower.contains('forecast') ||
            lower.contains('tomorrow') ||
            lower.contains('next '));

    final city = _extractCity(text, stripAirQualityTerms: wantsAirQuality);
    if (city == null || city.length < 2) return null;

    if (wantsAirQuality) {
      final days = _extractAirQualityDays(text);
      final focusDay = _extractAirQualityFocusDay(text);
      return _LocalIntent('get_air_quality', {
        'city': city,
        'days': days,
        'focus_day': focusDay,
      });
    }
    if (wantsForecast) {
      return _LocalIntent('get_daily_forecast', {'city': city, 'days': _extractDays(text)});
    }
    return _LocalIntent('get_current_weather', {'city': city});
  }

  String? _extractCity(String text, {bool stripAirQualityTerms = false}) {
    var s = text;
    const noise = [
      '请',
      '帮我',
      '查询',
      '看看',
      '告诉我',
      '今天',
      '现在',
      '当前',
      '明天',
      '后天',
      '未来',
      '周末',
      '天气',
      '怎么样',
      '如何',
      '多少度',
      '温度',
      '下雨',
      '下雪',
      '风大',
      '湿度',
      '预报',
      '？',
      '?',
      '。',
      '，',
      ',',
      '!',
      '！',
      'how',
      'is',
      'the',
      'weather',
      'in',
      'what',
      'about',
      'forecast',
      'for',
      'today',
      'now',
      'current',
    ];
    const airNoise = [
      '空气质量',
      '雾霾',
      'pm2.5',
      'pm10',
      'aqi',
      '污染',
      'air',
      'quality',
      'pollution',
    ];
    for (final word in noise) {
      s = s.replaceAll(word, ' ');
    }
    s = s.replaceAll(RegExp(r'\d+\s*天'), ' ');
    if (stripAirQualityTerms) {
      for (final word in airNoise) {
        s = s.replaceAll(RegExp(word, caseSensitive: false), ' ');
      }
    }
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length >= 2) return s;

    final m = RegExp(r'[\u4e00-\u9fffA-Za-z]{2,}').firstMatch(text);
    return m?.group(0);
  }

  int _extractDays(String text) {
    final m = RegExp(r'(\d+)\s*天').firstMatch(text);
    if (m != null) {
      return int.parse(m.group(1)!).clamp(1, 7);
    }
    final lower = text.toLowerCase();
    if (text.contains('明后天')) return 3;
    if (text.contains('后天') || lower.contains('day after tomorrow')) return 3;
    if (text.contains('明天') || lower.contains('tomorrow')) return 2;
    return 3;
  }

  /// Open-Meteo 的 forecast_days 从「今天」起算；days=1 只有今天。
  /// 逐时展示又从下一整点裁剪，故至少需要 2 天才能看到明天。
  int _resolveForecastDays(int requested) {
    final clamped = requested.clamp(1, 7);
    if (clamped < 2) return 2;
    return clamped;
  }

  int _resolveAirQualityDays(int requested) => requested.clamp(1, 7);

  int _extractAirQualityDays(String text) {
    final m = RegExp(r'(\d+)\s*天').firstMatch(text);
    if (m != null) {
      return int.parse(m.group(1)!).clamp(1, 7);
    }
    final lower = text.toLowerCase();
    if (text.contains('明后天')) return 3;
    if (text.contains('后天') || lower.contains('day after tomorrow')) return 3;
    if (text.contains('明天') || lower.contains('tomorrow')) return 2;
    return 1;
  }

  int _extractAirQualityFocusDay(String text) {
    final lower = text.toLowerCase();
    if (text.contains('后天') && !text.contains('明后天')) return 2;
    if (text.contains('明天') || lower.contains('tomorrow')) return 1;
    return 0;
  }

  int _resolveAirQualityFocusDay({
    required int days,
    required int? requested,
    required String userText,
  }) {
    if (requested != null) return requested.clamp(0, days - 1);
    final fromText = _extractAirQualityFocusDay(userText);
    return fromText.clamp(0, days - 1);
  }

  bool _isAirQualityQuery(String text) {
    final lower = text.toLowerCase();
    return text.contains('空气质量') ||
        text.contains('雾霾') ||
        text.contains('PM2.5') ||
        text.contains('pm2.5') ||
        text.contains('AQI') ||
        text.contains('aqi') ||
        lower.contains('air quality') ||
        lower.contains('pollution');
  }
}

class _LocalIntent {
  const _LocalIntent(this.toolName, this.args);

  final String toolName;
  final Map<String, dynamic> args;
}
