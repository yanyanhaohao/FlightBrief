/// Rule-based parsing for weather assistant queries when no LLM is available.
class LocalWeatherIntent {
  const LocalWeatherIntent({required this.toolName, required this.args});

  final String toolName;
  final Map<String, dynamic> args;
}

class LocalWeatherQueryParser {
  static const _phrases = [
    'day after tomorrow',
    'air quality',
    '空气质量',
    '明后天',
    '会下雨吗',
    '怎么样呢',
    '怎么样',
    'tomorrow',
    '接下来',
    'pm2.5',
    'pm10',
    '后天',
    '明天',
    '未来',
    '近期',
    '周末',
    '今天',
    '现在',
    '当前',
    '天气',
    '如何',
    '预报',
    '下雨吗',
    '下雪吗',
    '会下雨',
    '会下雪',
    '下雨',
    '下雪',
    '多少度',
    '温度',
    '湿度',
    '风大',
    '雾霾',
    '污染',
    'forecast',
    'weather',
    'current',
    'today',
    'about',
    'what',
    'please',
    '查询',
    '看看',
    '告诉我',
    '帮我',
    '请',
    'how',
    'the',
    'for',
    'in',
    'is',
    'air',
    'quality',
    'pollution',
    'aqi',
  ];

  static const _cityStopwords = {
    '天气',
    '怎么样',
    '如何呢',
    '如何',
    '明天',
    '后天',
    '明后天',
    '未来',
    '今天',
    '现在',
    '当前',
    '周末',
    '近期',
    '接下来',
    '预报',
    '下雨',
    '下雪',
    '会下',
    '会不会',
    '多少度',
    '温度',
    '湿度',
    '空气质量',
    '雾霾',
    '污染',
  };

  static LocalWeatherIntent? parse(String userText, {required bool english}) {
    final text = userText.trim();
    if (text.isEmpty) return null;

    final lower = text.toLowerCase();
    if (lower.contains('time') && (lower.contains('now') || text.contains('几点') || text.contains('时间'))) {
      return const LocalWeatherIntent(toolName: 'get_current_time', args: {});
    }

    final wantsAirQuality = text.contains('空气质量') ||
        text.contains('雾霾') ||
        lower.contains('pm2.5') ||
        lower.contains('pm10') ||
        lower.contains('aqi') ||
        lower.contains('air quality') ||
        lower.contains('pollution');

    final wantsForecast = !wantsAirQuality &&
        (text.contains('明后天') ||
            text.contains('明天') ||
            text.contains('后天') ||
            text.contains('未来') ||
            text.contains('接下来') ||
            text.contains('周末') ||
            text.contains('预报') ||
            text.contains('下雨') ||
            text.contains('下雪') ||
            lower.contains('forecast') ||
            lower.contains('tomorrow') ||
            lower.contains('next few days') ||
            lower.contains('next '));

    final city = extractCity(text, stripAirQualityTerms: wantsAirQuality);
    if (city == null || city.length < 2) return null;

    if (wantsAirQuality) {
      return LocalWeatherIntent(toolName: 'get_air_quality', args: {
        'city': city,
        'days': extractAirQualityDays(text),
        'focus_day': extractAirQualityFocusDay(text),
      });
    }
    if (wantsForecast) {
      return LocalWeatherIntent(toolName: 'get_daily_forecast', args: {
        'city': city,
        'days': extractForecastDays(text),
      });
    }
    return LocalWeatherIntent(toolName: 'get_current_weather', args: {'city': city});
  }

  static String? extractCity(String text, {bool stripAirQualityTerms = false}) {
    final cleaned = _stripPhrases(text, extraAirQuality: stripAirQualityTerms);

    final enCity = RegExp(
      r'(?:weather|forecast|temperature|air quality)\s+in\s+([a-z][a-z\s\-]{1,40})',
      caseSensitive: false,
    ).firstMatch(text);
    if (enCity != null) {
      final token = enCity.group(1)!.trim().split(RegExp(r'\s+')).first;
      if (token.length >= 2) return token;
    }

    final enBare = RegExp(r'\bin\s+([a-z][a-z\s\-]{1,40})', caseSensitive: false).firstMatch(text);
    if (enBare != null) {
      final token = enBare.group(1)!.trim().split(RegExp(r'\s+')).first;
      if (token.length >= 2) return token;
    }

    final compact = cleaned.replaceAll(RegExp(r'\s+'), '');
    if (compact.isEmpty) return null;

    final lead = RegExp(r'^([\u4e00-\u9fff]{2,8})').firstMatch(compact);
    if (lead != null) {
      final candidate = lead.group(1)!;
      if (!_cityStopwords.contains(candidate)) return candidate;
    }

    for (final m in RegExp(r'[\u4e00-\u9fff]{2,8}').allMatches(compact)) {
      final candidate = m.group(0)!;
      if (!_cityStopwords.contains(candidate)) return candidate;
    }

    return null;
  }

  static int extractForecastDays(String text) {
    return _extractDaysFromText(text, defaultDays: 3);
  }

  static int extractAirQualityDays(String text) {
    return _extractDaysFromText(text, defaultDays: 1);
  }

  static int extractAirQualityFocusDay(String text) {
    final lower = text.toLowerCase();
    if (text.contains('后天') && !text.contains('明后天')) return 2;
    if (text.contains('明天') || lower.contains('tomorrow')) return 1;
    return 0;
  }

  static String _stripPhrases(String text, {bool extraAirQuality = false}) {
    var s = text;
    final phrases = List<String>.from(_phrases);
    if (extraAirQuality) {
      phrases.addAll(['空气质量', '雾霾', '污染', 'air quality', 'pollution']);
    }
    phrases.sort((a, b) => b.length.compareTo(a.length));
    for (final phrase in phrases) {
      s = s.replaceAll(RegExp(RegExp.escape(phrase), caseSensitive: false), ' ');
    }
    s = _stripDayCountPhrases(s);
    s = s.replaceAll(RegExp(r'[？?。，,!！\s]+'), ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _stripDayCountPhrases(String s) {
    return s
        .replaceAll(RegExp(r'[一二两三四五六七八九十\d]+天'), ' ')
        .replaceAll(RegExp(r'\d+\s*day', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'(next|coming)\s+\d+\s*days?', caseSensitive: false), ' ');
  }

  static int _extractDaysFromText(String text, {required int defaultDays}) {
    final fromCount = _parseDayCount(text);
    if (fromCount != null) return fromCount.clamp(1, 7);

    final lower = text.toLowerCase();
    if (text.contains('明后天')) return 3;
    if (text.contains('后天') || lower.contains('day after tomorrow')) return 3;
    if (text.contains('明天') || lower.contains('tomorrow')) return 2;
    if (text.contains('未来') || text.contains('接下来') || lower.contains('next ')) return 3;
    return defaultDays;
  }

  static int? _parseDayCount(String text) {
    final digit = RegExp(r'(\d+)\s*天').firstMatch(text);
    if (digit != null) return int.parse(digit.group(1)!);

    const zhDigits = {
      '一': 1,
      '二': 2,
      '两': 2,
      '三': 3,
      '四': 4,
      '五': 5,
      '六': 6,
      '七': 7,
      '八': 8,
      '九': 9,
      '十': 10,
    };
    final zh = RegExp(r'([一二两三四五六七八九十]+)天').firstMatch(text);
    if (zh == null) return null;
    final raw = zh.group(1)!;
    if (raw.length == 1) return zhDigits[raw];
    if (raw == '十') return 10;
    if (raw.startsWith('十') && raw.length == 2) {
      return 10 + (zhDigits[raw[1]] ?? 0);
    }
    if (raw.endsWith('十') && raw.length == 2) {
      return (zhDigits[raw[0]] ?? 0) * 10;
    }
    return null;
  }
}
