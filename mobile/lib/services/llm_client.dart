import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/agent_settings.dart';

class LlmToolCall {
  const LlmToolCall({
    required this.id,
    required this.name,
    required this.arguments,
  });

  final String id;
  final String name;
  final Map<String, dynamic> arguments;
}

class LlmAssistantTurn {
  const LlmAssistantTurn({
    this.content,
    this.toolCalls = const [],
  });

  final String? content;
  final List<LlmToolCall> toolCalls;
}

class LlmClient {
  Future<LlmAssistantTurn> chat({
    required AgentSettings settings,
    required List<Map<String, dynamic>> messages,
    required List<Map<String, dynamic>> tools,
  }) async {
    final base = settings.baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base/v1/chat/completions');
    final body = {
      'model': settings.model,
      'messages': messages,
      'tools': tools,
      'tool_choice': 'auto',
      'temperature': 0.2,
    };

    final res = await http
        .post(
          uri,
          headers: {
            'Authorization': 'Bearer ${settings.apiKey.trim()}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));

    if (res.statusCode != 200) {
      throw StateError('LLM request failed (${res.statusCode}): ${res.body}');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? [];
    if (choices.isEmpty) {
      throw StateError('LLM returned no choices');
    }

    final message = (choices.first as Map<String, dynamic>)['message'] as Map<String, dynamic>? ?? {};
    final content = message['content']?.toString();
    final rawTools = message['tool_calls'] as List<dynamic>? ?? [];
    final toolCalls = rawTools.map((raw) {
      final j = raw as Map<String, dynamic>;
      final fn = j['function'] as Map<String, dynamic>? ?? {};
      final argsRaw = fn['arguments']?.toString() ?? '{}';
      Map<String, dynamic> args;
      try {
        args = Map<String, dynamic>.from(jsonDecode(argsRaw) as Map);
      } catch (_) {
        args = {'raw': argsRaw};
      }
      return LlmToolCall(
        id: j['id']?.toString() ?? '',
        name: fn['name']?.toString() ?? '',
        arguments: args,
      );
    }).toList();

    return LlmAssistantTurn(content: content, toolCalls: toolCalls);
  }
}

const agentToolDefinitions = [
  {
    'type': 'function',
    'function': {
      'name': 'get_current_weather',
      'description': 'Get current weather for a city or place name.',
      'parameters': {
        'type': 'object',
        'properties': {
          'city': {'type': 'string', 'description': 'City or place name, e.g. Beijing, 成都'},
        },
        'required': ['city'],
      },
    },
  },
  {
    'type': 'function',
    'function': {
      'name': 'get_daily_forecast',
      'description':
          'Get daily weather forecast. Open-Meteo counts from today: use days=2 for tomorrow, days=3 for day-after-tomorrow, etc. Never use days=1 when the user asks about tomorrow.',
      'parameters': {
        'type': 'object',
        'properties': {
          'city': {'type': 'string', 'description': 'City or place name'},
          'days': {
            'type': 'integer',
            'description': 'Calendar days from today (inclusive), 2-7. Use 2 for tomorrow-only questions.',
            'default': 3,
          },
        },
        'required': ['city'],
      },
    },
  },
  {
    'type': 'function',
    'function': {
      'name': 'get_air_quality',
      'description':
          'Get air quality forecast (current + hourly/daily US AQI, PM2.5, PM10, O₃ via CAMS). '
          'Use ONLY this tool when the user asks about air quality — never combine with weather tools. '
          'days=1 for today/current, days=2 when they ask about tomorrow, days=3 for day-after-tomorrow, etc.',
      'parameters': {
        'type': 'object',
        'properties': {
          'city': {'type': 'string', 'description': 'City or place name, e.g. Beijing, 成都'},
          'days': {
            'type': 'integer',
            'description':
                'Calendar days from today (inclusive), 1-7. Default 1 for general air quality; use 2 for tomorrow.',
            'default': 1,
          },
          'focus_day': {
            'type': 'integer',
            'description': 'Which day the user cares about: 0=today (default), 1=tomorrow, 2=day after tomorrow.',
            'default': 0,
          },
        },
        'required': ['city'],
      },
    },
  },
  {
    'type': 'function',
    'function': {
      'name': 'get_current_time',
      'description': 'Get the current local date and time on the device.',
      'parameters': {
        'type': 'object',
        'properties': {},
      },
    },
  },
];

String agentSystemPrompt({required bool english}) {
  if (english) {
    return 'You are a helpful weather assistant inside the FlightBrief aviation app. '
        'Use tools for weather and air quality. The app shows structured cards — reply in 1-2 short sentences only. '
        'For air quality questions (AQI, PM2.5, 空气质量), call get_air_quality only — do not call weather tools. '
        'Match get_air_quality days/focus_day to the user question; tool results include the forecast text you should summarize.';
  }
  return '你是航报通 App 内的天气智能助手。App 会以卡片展示 Open-Meteo 数据，你只需用 1～2 句话补充总结即可。'
      '用户问空气质量（AQI、PM2.5、雾霾等）时只调用 get_air_quality，不要同时调用天气工具；'
      '根据问题设置 days 与 focus_day，并依据工具返回的预报文本总结，勿与卡片数据矛盾。';
}
