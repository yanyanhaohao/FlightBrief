import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/open_meteo_models.dart';

const _userAgent = 'TAF-METAR-Mobile/0.1 (Flutter; Open-Meteo weather agent)';

/// ECMWF IFS open-data, 0.25° global (~25 km). See https://open-meteo.com/en/docs/ecmwf-api
const _weatherModel = 'ecmwf_ifs025';

const _forecastBaseUrl = 'https://api.open-meteo.com/v1/forecast';

class OpenMeteoClient {
  Future<List<GeoLocation>> searchLocations(String query, {String language = 'zh'}) async {
    final q = query.trim();
    if (q.length < 2) return [];

    final uri = Uri.parse('https://geocoding-api.open-meteo.com/v1/search').replace(
      queryParameters: {
        'name': q,
        'count': '5',
        'language': language,
        'format': 'json',
      },
    );

    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw StateError('Open-Meteo geocoding failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final results = body['results'] as List<dynamic>? ?? [];
    return results.map((raw) {
      final j = raw as Map<String, dynamic>;
      return GeoLocation(
        name: j['name']?.toString() ?? q,
        latitude: (j['latitude'] as num).toDouble(),
        longitude: (j['longitude'] as num).toDouble(),
        country: j['country']?.toString() ?? '',
        admin1: j['admin1']?.toString() ?? '',
        timezone: j['timezone']?.toString() ?? 'Asia/Shanghai',
      );
    }).toList();
  }

  Future<GeoLocation> resolveLocation(String query, {String language = 'zh'}) async {
    final hits = await searchLocations(query, language: language);
    if (hits.isEmpty) {
      throw StateError('未找到地点：$query');
    }
    return hits.first;
  }

  Future<CurrentWeatherSnapshot> fetchCurrentWeather(
    String query, {
    String language = 'zh',
    GeoLocation? location,
  }) async {
    final loc = location ?? await resolveLocation(query, language: language);
    final uri = Uri.parse(_forecastBaseUrl).replace(
      queryParameters: {
        'latitude': loc.latitude.toString(),
        'longitude': loc.longitude.toString(),
        'models': _weatherModel,
        'current': [
          'temperature_2m',
          'relative_humidity_2m',
          'apparent_temperature',
          'precipitation',
          'weather_code',
          'wind_speed_10m',
          'wind_direction_10m',
        ].join(','),
        'timezone': loc.timezone,
      },
    );

    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw StateError('Open-Meteo forecast failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final current = body['current'] as Map<String, dynamic>? ?? {};
    final timeRaw = current['time']?.toString() ?? DateTime.now().toIso8601String();

    return CurrentWeatherSnapshot(
      location: loc,
      observedAt: DateTime.parse(timeRaw),
      temperatureC: (current['temperature_2m'] as num?)?.toDouble() ?? 0,
      apparentTemperatureC: (current['apparent_temperature'] as num?)?.toDouble(),
      humidityPct: (current['relative_humidity_2m'] as num?)?.round() ?? 0,
      windSpeedKmh: (current['wind_speed_10m'] as num?)?.toDouble() ?? 0,
      windDirectionDeg: (current['wind_direction_10m'] as num?)?.round(),
      precipitationMm: (current['precipitation'] as num?)?.toDouble() ?? 0,
      weatherCode: (current['weather_code'] as num?)?.round() ?? 0,
    );
  }

  Future<DailyForecastSnapshot> fetchDailyForecast(
    String query, {
    int days = 3,
    String language = 'zh',
    GeoLocation? location,
  }) async {
    final loc = location ?? await resolveLocation(query, language: language);
    final safeDays = days.clamp(1, 7);
    final uri = Uri.parse(_forecastBaseUrl).replace(
      queryParameters: {
        'latitude': loc.latitude.toString(),
        'longitude': loc.longitude.toString(),
        'models': _weatherModel,
        'daily': [
          'weather_code',
          'temperature_2m_max',
          'temperature_2m_min',
          'precipitation_sum',
          'precipitation_probability_max',
        ].join(','),
        'forecast_days': '$safeDays',
        'timezone': loc.timezone,
      },
    );

    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw StateError('Open-Meteo daily forecast failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final daily = body['daily'] as Map<String, dynamic>? ?? {};
    final dates = (daily['time'] as List<dynamic>? ?? []).cast<String>();
    final codes = (daily['weather_code'] as List<dynamic>? ?? []).cast<num>();
    final maxTemps = (daily['temperature_2m_max'] as List<dynamic>? ?? []).cast<num>();
    final minTemps = (daily['temperature_2m_min'] as List<dynamic>? ?? []).cast<num>();
    final precipSums = (daily['precipitation_sum'] as List<dynamic>? ?? []).cast<num>();
    final precipProbs = (daily['precipitation_probability_max'] as List<dynamic>? ?? []).cast<num>();

    final forecastDays = <DailyForecastDay>[];
    for (var i = 0; i < dates.length; i++) {
      forecastDays.add(
        DailyForecastDay(
          date: DateTime.parse(dates[i]),
          weatherCode: i < codes.length ? codes[i].round() : 0,
          tempMaxC: i < maxTemps.length ? maxTemps[i].toDouble() : 0,
          tempMinC: i < minTemps.length ? minTemps[i].toDouble() : 0,
          precipitationSumMm: i < precipSums.length ? precipSums[i].toDouble() : 0,
          precipitationProbabilityMaxPct: i < precipProbs.length ? precipProbs[i].round() : null,
        ),
      );
    }

    return DailyForecastSnapshot(location: loc, days: forecastDays);
  }

  /// ECMWF IFS hourly forecast via Open-Meteo — one point per hour (24×forecast_days).
  Future<HourlyForecastSnapshot> fetchHourlyForecast(
    String query, {
    int days = 5,
    String language = 'zh',
    GeoLocation? location,
  }) async {
    final loc = location ?? await resolveLocation(query, language: language);
    final safeDays = days.clamp(1, 7);
    final uri = Uri.parse(_forecastBaseUrl).replace(
      queryParameters: {
        'latitude': loc.latitude.toString(),
        'longitude': loc.longitude.toString(),
        'models': _weatherModel,
        'hourly': [
          'temperature_2m',
          'relative_humidity_2m',
          'wind_speed_10m',
          'wind_direction_10m',
          'wind_gusts_10m',
          'precipitation',
          'precipitation_probability',
          'weather_code',
          'cloud_cover',
          'cloud_cover_low',
        ].join(','),
        'forecast_days': '$safeDays',
        'timezone': loc.timezone,
      },
    );

    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw StateError('Open-Meteo hourly forecast failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final utcOffsetSeconds = (body['utc_offset_seconds'] as num?)?.round() ?? 0;
    final hourly = body['hourly'] as Map<String, dynamic>? ?? {};
    final times = (hourly['time'] as List<dynamic>? ?? []).cast<String>();
    final temps = (hourly['temperature_2m'] as List<dynamic>? ?? []).cast<num>();
    final humidity = (hourly['relative_humidity_2m'] as List<dynamic>? ?? []).cast<num>();
    final wind = (hourly['wind_speed_10m'] as List<dynamic>? ?? []).cast<num>();
    final windDir = (hourly['wind_direction_10m'] as List<dynamic>? ?? []).cast<num>();
    final windGust = (hourly['wind_gusts_10m'] as List<dynamic>? ?? []).cast<num>();
    final precip = (hourly['precipitation'] as List<dynamic>? ?? []).cast<num>();
    final precipProb = (hourly['precipitation_probability'] as List<dynamic>? ?? []).cast<num>();
    final codes = (hourly['weather_code'] as List<dynamic>? ?? []).cast<num>();
    final cloudCover = hourly['cloud_cover'] as List<dynamic>? ?? [];
    final cloudCoverLow = hourly['cloud_cover_low'] as List<dynamic>? ?? [];

    final points = <HourlyForecastPoint>[];
    for (var i = 0; i < times.length; i++) {
      points.add(
        HourlyForecastPoint(
          time: DateTime.parse(times[i]),
          temperatureC: i < temps.length ? temps[i].toDouble() : 0,
          humidityPct: i < humidity.length ? humidity[i].round() : 0,
          windSpeedKmh: i < wind.length ? wind[i].toDouble() : 0,
          weatherCode: i < codes.length ? codes[i].round() : 0,
          precipitationProbabilityPct: i < precipProb.length ? precipProb[i].round() : null,
          precipitationMm: i < precip.length ? precip[i].toDouble() : 0,
          windGustKmh: i < windGust.length ? windGust[i].toDouble() : 0,
          windDirectionDeg: i < windDir.length ? windDir[i].round() : null,
          cloudCoverPct: _optionalPct(cloudCover, i),
          cloudCoverLowPct: _optionalPct(cloudCoverLow, i),
        ),
      );
    }

    return HourlyForecastSnapshot(
      location: loc,
      points: trimHourlyFromNextForecastHour(points, utcOffsetSeconds: utcOffsetSeconds),
    );
  }

  /// 预报展示起点：若当前恰为整点则用该整点，否则用下一个整点（按地点时区）。
  static int? _optionalPct(List<dynamic> values, int index) {
    if (index >= values.length || values[index] == null) return null;
    return (values[index] as num).round().clamp(0, 100);
  }

  static DateTime nextForecastHourLocal(int utcOffsetSeconds) {
    final now = DateTime.now().toUtc().add(Duration(seconds: utcOffsetSeconds));
    final onHour = now.minute == 0 && now.second == 0 && now.millisecond == 0 && now.microsecond == 0;
    if (onHour) {
      return DateTime(now.year, now.month, now.day, now.hour);
    }
    return DateTime(now.year, now.month, now.day, now.hour).add(const Duration(hours: 1));
  }

  static List<HourlyForecastPoint> trimHourlyFromNextForecastHour(
    List<HourlyForecastPoint> points, {
    required int utcOffsetSeconds,
  }) {
    if (points.isEmpty) return points;
    final start = nextForecastHourLocal(utcOffsetSeconds);
    return points.where((p) {
      final slot = DateTime(p.time.year, p.time.month, p.time.day, p.time.hour);
      return !slot.isBefore(start);
    }).toList();
  }

  static String weatherEmoji(int code) {
    if (code == 0) return '☀️';
    if (code <= 3) return '⛅';
    if (code == 45 || code == 48) return '🌫️';
    if (code >= 51 && code <= 67) return '🌧️';
    if (code >= 71 && code <= 77) return '❄️';
    if (code >= 80 && code <= 82) return '🌦️';
    if (code >= 95) return '⛈️';
    return '🌡️';
  }

  Future<AirQualitySnapshot> fetchAirQuality(
    String query, {
    String language = 'zh',
    GeoLocation? location,
  }) async {
    final forecast = await fetchAirQualityForecast(query, language: language, location: location);
    return forecast.current;
  }

  /// CAMS air quality forecast — current + hourly US AQI / PM2.5 / PM10 / O₃.
  Future<AirQualityForecastSnapshot> fetchAirQualityForecast(
    String query, {
    int days = 5,
    String language = 'zh',
    GeoLocation? location,
  }) async {
    final loc = location ?? await resolveLocation(query, language: language);
    final safeDays = days.clamp(1, 7);
    final uri = Uri.parse('https://air-quality-api.open-meteo.com/v1/air-quality').replace(
      queryParameters: {
        'latitude': loc.latitude.toString(),
        'longitude': loc.longitude.toString(),
        'current': [
          'us_aqi',
          'pm2_5',
          'pm10',
          'ozone',
          'nitrogen_dioxide',
        ].join(','),
        'hourly': [
          'us_aqi',
          'pm2_5',
          'pm10',
          'ozone',
        ].join(','),
        'forecast_days': '$safeDays',
        'timezone': loc.timezone,
      },
    );

    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw StateError('Open-Meteo air quality failed (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final utcOffsetSeconds = (body['utc_offset_seconds'] as num?)?.round() ?? 0;
    final current = body['current'] as Map<String, dynamic>? ?? {};
    final timeRaw = current['time']?.toString() ?? DateTime.now().toIso8601String();
    final observedAt = DateTime.parse(timeRaw);

    final currentSnap = AirQualitySnapshot(
      location: loc,
      observedAt: observedAt,
      usAqi: (current['us_aqi'] as num?)?.round(),
      pm25: (current['pm2_5'] as num?)?.toDouble(),
      pm10: (current['pm10'] as num?)?.toDouble(),
      ozone: (current['ozone'] as num?)?.toDouble(),
      nitrogenDioxide: (current['nitrogen_dioxide'] as num?)?.toDouble(),
    );

    final hourly = body['hourly'] as Map<String, dynamic>? ?? {};
    final times = (hourly['time'] as List<dynamic>? ?? []).cast<String>();
    final usAqi = (hourly['us_aqi'] as List<dynamic>? ?? []).cast<num>();
    final pm25 = (hourly['pm2_5'] as List<dynamic>? ?? []).cast<num>();
    final pm10 = (hourly['pm10'] as List<dynamic>? ?? []).cast<num>();
    final ozone = (hourly['ozone'] as List<dynamic>? ?? []).cast<num>();

    final rawPoints = <HourlyAirQualityPoint>[];
    for (var i = 0; i < times.length; i++) {
      rawPoints.add(
        HourlyAirQualityPoint(
          time: DateTime.parse(times[i]),
          usAqi: i < usAqi.length ? usAqi[i].round() : null,
          pm25: i < pm25.length ? pm25[i].toDouble() : null,
          pm10: i < pm10.length ? pm10[i].toDouble() : null,
          ozone: i < ozone.length ? ozone[i].toDouble() : null,
        ),
      );
    }

    final points = trimHourlyAirQualityFromNextForecastHour(rawPoints, utcOffsetSeconds: utcOffsetSeconds);
    final dailyDays = _aggregateDailyAirQuality(points, currentSnap);

    return AirQualityForecastSnapshot(
      location: loc,
      current: currentSnap,
      days: dailyDays,
      points: points,
    );
  }

  static List<HourlyAirQualityPoint> trimHourlyAirQualityFromNextForecastHour(
    List<HourlyAirQualityPoint> points, {
    required int utcOffsetSeconds,
  }) {
    if (points.isEmpty) return points;
    final start = nextForecastHourLocal(utcOffsetSeconds);
    return points.where((p) {
      final slot = DateTime(p.time.year, p.time.month, p.time.day, p.time.hour);
      return !slot.isBefore(start);
    }).toList();
  }

  static List<DailyAirQualityDay> _aggregateDailyAirQuality(
    List<HourlyAirQualityPoint> points,
    AirQualitySnapshot current,
  ) {
    if (points.isEmpty) return [];

    final grouped = <DateTime, List<HourlyAirQualityPoint>>{};
    for (final p in points) {
      final key = DateTime(p.time.year, p.time.month, p.time.day);
      grouped.putIfAbsent(key, () => []).add(p);
    }

    final today = DateTime(current.observedAt.year, current.observedAt.month, current.observedAt.day);
    final keys = grouped.keys.toList()..sort();

    return keys.map((date) {
      final dayPoints = grouped[date]!;
      int? maxAqi;
      for (final p in dayPoints) {
        if (p.usAqi == null) continue;
        maxAqi = maxAqi == null ? p.usAqi : (p.usAqi! > maxAqi! ? p.usAqi : maxAqi);
      }
      final isToday = date.year == today.year && date.month == today.month && date.day == today.day;
      final display = isToday ? (current.usAqi ?? maxAqi) : maxAqi;
      return DailyAirQualityDay(date: date, displayAqi: display, maxUsAqi: maxAqi);
    }).toList();
  }

  static String usAqiLabel(int aqi, {bool english = false}) {
    if (english) {
      if (aqi <= 50) return 'Good';
      if (aqi <= 100) return 'Moderate';
      if (aqi <= 150) return 'Unhealthy for sensitive groups';
      if (aqi <= 200) return 'Unhealthy';
      if (aqi <= 300) return 'Very unhealthy';
      return 'Hazardous';
    }
    if (aqi <= 50) return '优';
    if (aqi <= 100) return '良';
    if (aqi <= 150) return '轻度污染';
    if (aqi <= 200) return '中度污染';
    if (aqi <= 300) return '重度污染';
    return '严重污染';
  }

  static String formatAirQuality(AirQualitySnapshot aq, {bool english = false}) {
    final loc = aq.location.label;
    final parts = <String>[];

    if (aq.usAqi != null) {
      final level = usAqiLabel(aq.usAqi!, english: english);
      parts.add(english ? 'US AQI ${aq.usAqi} ($level)' : 'US AQI ${aq.usAqi}（$level）');
    }
    if (aq.pm25 != null) {
      parts.add(english ? 'PM2.5 ${aq.pm25!.toStringAsFixed(1)} μg/m³' : 'PM2.5 ${aq.pm25!.toStringAsFixed(1)} μg/m³');
    }
    if (aq.pm10 != null) {
      parts.add(english ? 'PM10 ${aq.pm10!.toStringAsFixed(1)} μg/m³' : 'PM10 ${aq.pm10!.toStringAsFixed(1)} μg/m³');
    }
    if (aq.ozone != null) {
      parts.add(english ? 'O₃ ${aq.ozone!.toStringAsFixed(1)} μg/m³' : '臭氧 ${aq.ozone!.toStringAsFixed(1)} μg/m³');
    }

    if (parts.isEmpty) {
      return english ? '$loc: air quality data unavailable.' : '$loc：暂无空气质量数据。';
    }
    return english ? '$loc: ${parts.join(', ')}.' : '$loc：${parts.join('，')}。';
  }

  static String formatAirQualityForecast(
    AirQualityForecastSnapshot fc, {
    bool english = false,
  }) {
    final loc = fc.location.label;
    final lines = <String>[formatAirQuality(fc.current, english: english)];

    if (fc.days.isEmpty) return lines.join('\n');

    lines.add(english ? 'Daily AQI forecast (CAMS model):' : '逐日 AQI 预报（CAMS 模式）：');
    for (var i = 0; i < fc.days.length; i++) {
      final day = fc.days[i];
      final aqi = day.displayAqi;
      final dateLabel = english
          ? '${day.date.month}/${day.date.day}'
          : '${day.date.month}月${day.date.day}日';
      if (aqi == null) {
        lines.add(english ? '$dateLabel: no data' : '$dateLabel：暂无数据');
        continue;
      }
      final level = usAqiLabel(aqi, english: english);
      final focus = i == fc.focusDayIndex;
      final prefix = focus ? (english ? '[focus] ' : '【关注】') : '';
      lines.add(english
          ? '$prefix$dateLabel: US AQI $aqi ($level)'
          : '$prefix$dateLabel：US AQI $aqi（$level）');
    }

    if (fc.points.isNotEmpty) {
      lines.add(english ? 'Hourly air quality (CAMS model):' : '逐时空气质量（CAMS 模式）：');
      DateTime? currentDay;
      for (final p in fc.points) {
        final day = DateTime(p.time.year, p.time.month, p.time.day);
        if (currentDay == null ||
            day.year != currentDay.year ||
            day.month != currentDay.month ||
            day.day != currentDay.day) {
          currentDay = day;
          final dayLabel = english
              ? '${day.month}/${day.day}'
              : '${day.month}月${day.day}日';
          lines.add(dayLabel);
        }
        final hour = p.time.hour.toString().padLeft(2, '0');
        final aqi = p.usAqi?.toString() ?? '–';
        final pm25 = p.pm25 != null ? p.pm25!.toStringAsFixed(1) : '–';
        final pm10 = p.pm10 != null ? p.pm10!.toStringAsFixed(1) : '–';
        final o3 = p.ozone != null ? p.ozone!.toStringAsFixed(1) : '–';
        lines.add(english
            ? '  $hour:00  AQI $aqi  PM2.5 $pm25  PM10 $pm10  O₃ $o3 μg/m³'
            : '  $hour:00  AQI $aqi  PM2.5 $pm25  PM10 $pm10  O₃ $o3 μg/m³');
      }
    }

    return lines.join('\n');
  }

  static String weatherCodeLabel(int code, {bool english = false}) {
    if (english) {
      if (code == 0) return 'Clear';
      if (code <= 3) return 'Partly cloudy';
      if (code == 45 || code == 48) return 'Fog';
      if (code >= 51 && code <= 67) return 'Rain';
      if (code >= 71 && code <= 77) return 'Snow';
      if (code >= 80 && code <= 82) return 'Showers';
      if (code >= 95) return 'Thunderstorm';
      return 'Unknown';
    }
    if (code == 0) return '晴';
    if (code <= 3) return '多云';
    if (code == 45 || code == 48) return '雾';
    if (code >= 51 && code <= 67) return '雨';
    if (code >= 71 && code <= 77) return '雪';
    if (code >= 80 && code <= 82) return '阵雨';
    if (code >= 95) return '雷暴';
    return '未知';
  }

  static String formatCurrent(CurrentWeatherSnapshot wx, {bool english = false}) {
    final loc = wx.location.label;
    final desc = weatherCodeLabel(wx.weatherCode, english: english);
    final temp = wx.temperatureC.toStringAsFixed(1);
    final humidity = wx.humidityPct;
    final wind = wx.windSpeedKmh.toStringAsFixed(1);
    final precip = wx.precipitationMm;

    if (english) {
      final feel = wx.apparentTemperatureC;
      final feelPart = feel != null ? ', feels like ${feel.toStringAsFixed(1)}°C' : '';
      final rainPart = precip > 0 ? ', precipitation ${precip.toStringAsFixed(1)} mm' : '';
      return '$loc: $desc, $temp°C$feelPart, humidity $humidity%, wind $wind km/h$rainPart.';
    }

    final feel = wx.apparentTemperatureC;
    final feelPart = feel != null ? '，体感 ${feel.toStringAsFixed(1)}°C' : '';
    final rainPart = precip > 0 ? '，降水 ${precip.toStringAsFixed(1)} mm' : '';
    return '$loc：$desc，$temp°C$feelPart，湿度 $humidity%，风速 $wind km/h$rainPart。';
  }

  static String formatDaily(DailyForecastSnapshot forecast, {bool english = false}) {
    final buf = StringBuffer();
    buf.writeln(english ? '${forecast.location.label} — daily forecast:' : '${forecast.location.label} — 逐日预报：');
    for (final day in forecast.days) {
      final label = english
          ? '${day.date.month}/${day.date.day}'
          : '${day.date.month}月${day.date.day}日';
      final desc = weatherCodeLabel(day.weatherCode, english: english);
      final prob = day.precipitationProbabilityMaxPct;
      final probPart = prob != null
          ? (english ? ', rain chance $prob%' : '，降水概率 $prob%')
          : '';
      buf.writeln(
        english
            ? '$label: $desc, ${day.tempMinC.toStringAsFixed(0)}–${day.tempMaxC.toStringAsFixed(0)}°C$probPart'
            : '$label：$desc，${day.tempMinC.toStringAsFixed(0)}–${day.tempMaxC.toStringAsFixed(0)}°C$probPart',
      );
    }
    return buf.toString().trim();
  }

  /// Text bundle for LLM tool results: daily summary + cloud summary + hourly detail.
  static String formatWeatherForecastText({
    required DailyForecastSnapshot daily,
    HourlyForecastSnapshot? hourly,
    bool english = false,
  }) {
    final parts = [formatDaily(daily, english: english)];
    if (hourly != null && hourly.points.isNotEmpty) {
      final cloudSummary = formatCloudSummary(hourly, english: english);
      if (cloudSummary.isNotEmpty) parts.add(cloudSummary);
      parts.add(formatHourly(hourly, english: english));
    }
    return parts.join('\n\n');
  }

  /// Per-day cloud okta range for LLM (0–10 = API % ÷ 10 rounded).
  static String formatCloudSummary(HourlyForecastSnapshot hourly, {bool english = false}) {
    if (hourly.points.isEmpty) return '';

    final grouped = <DateTime, List<HourlyForecastPoint>>{};
    for (final p in hourly.points) {
      final key = DateTime(p.time.year, p.time.month, p.time.day);
      grouped.putIfAbsent(key, () => []).add(p);
    }

    final buf = StringBuffer();
    buf.writeln(
      english
          ? 'Cloud summary (0–10 okta = API cloud % ÷ 10 rounded; 68%→7, higher=more cloud):'
          : '云量摘要（0–10 量程 = API 云量%÷10 四舍五入，68%→7，数值越大云越多）：',
    );

    final keys = grouped.keys.toList()..sort();
    for (final day in keys) {
      final pts = grouped[day]!;
      final clouds = pts.map((p) => p.cloudCoverOkta).whereType<int>().toList();
      final lows = pts.map((p) => p.cloudCoverLowOkta).whereType<int>().toList();
      final dayLabel = english
          ? '${day.month}/${day.day}'
          : '${day.month}月${day.day}日';

      if (clouds.isEmpty && lows.isEmpty) {
        buf.writeln(english ? '$dayLabel: no cloud data' : '$dayLabel：暂无云量数据');
        continue;
      }

      String range(List<int> values) {
        if (values.isEmpty) return '–';
        final minV = values.reduce((a, b) => a < b ? a : b);
        final maxV = values.reduce((a, b) => a > b ? a : b);
        return minV == maxV ? '$minV' : '$minV–$maxV';
      }

      buf.writeln(
        english
            ? '$dayLabel  total cloud okta ${range(clouds)}  low cloud okta ${range(lows)}'
            : '$dayLabel  总云量${range(clouds)}  低云${range(lows)}',
      );
    }

    return buf.toString().trim();
  }

  static String formatHourly(HourlyForecastSnapshot hourly, {bool english = false}) {
    if (hourly.points.isEmpty) {
      return english ? 'No hourly forecast data.' : '暂无逐时预报数据。';
    }

    final buf = StringBuffer();
    buf.writeln(
      english
          ? '${hourly.location.label} — hourly forecast (ECMWF model):'
          : '${hourly.location.label} — 逐时预报（ECMWF 模式）：',
    );
    buf.writeln(
      english
          ? 'Cloud fields use 0–10 okta (API %÷10 rounded). Always weigh cloud with temp and rain.'
          : '总云量/低云为 0–10 量程（非百分比）。解读时请与温度、降水一并考虑。',
    );

    DateTime? currentDay;
    for (final p in hourly.points) {
      final day = DateTime(p.time.year, p.time.month, p.time.day);
      if (currentDay == null ||
          day.year != currentDay.year ||
          day.month != currentDay.month ||
          day.day != currentDay.day) {
        currentDay = day;
        final dayLabel = english
            ? '${day.month}/${day.day}'
            : '${day.month}月${day.day}日';
        buf.writeln(dayLabel);
      }

      final hour = p.time.hour.toString().padLeft(2, '0');
      final desc = weatherCodeLabel(p.weatherCode, english: english);
      final temp = p.temperatureC.toStringAsFixed(0);
      final humidity = p.humidityPct;
      final wind = p.windSpeedMs.toStringAsFixed(0);
      final gust = p.windGustMs.toStringAsFixed(0);
      final rain = p.precipitationMm;
      final rainText = rain >= 0.05 ? rain.toStringAsFixed(1) : '0';
      final cloud = p.cloudCoverOkta?.toString() ?? '–';
      final lowCloud = p.cloudCoverLowOkta?.toString() ?? '–';
      final dir = p.windDirectionDeg;

      if (english) {
        final dirPart = dir != null ? ', wind dir ${dir}°' : '';
        buf.writeln(
          '  $hour:00  $desc  ${temp}°C  RH $humidity%  '
          'wind ${wind}m/s  gust ${gust}m/s$dirPart  rain ${rainText}mm  '
          'cloud $cloud  low cloud $lowCloud',
        );
      } else {
        final dirPart = dir != null ? '，风向${dir}°' : '';
        buf.writeln(
          '  $hour:00  $desc  ${temp}°C  湿度$humidity%  '
          '风${wind}m/s  阵风${gust}m/s$dirPart  雨${rainText}mm  '
          '总云量$cloud  低云$lowCloud',
        );
      }
    }

    return buf.toString().trim();
  }
}
