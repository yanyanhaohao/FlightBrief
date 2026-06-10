class GeoLocation {
  const GeoLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.country,
    this.admin1 = '',
    this.timezone = 'Asia/Shanghai',
  });

  final String name;
  final double latitude;
  final double longitude;
  final String country;
  final String admin1;
  final String timezone;

  String get label {
    if (admin1.isNotEmpty && admin1 != name) {
      return '$name · $admin1 · $country';
    }
    return '$name · $country';
  }
}

class CurrentWeatherSnapshot {
  const CurrentWeatherSnapshot({
    required this.location,
    required this.observedAt,
    required this.temperatureC,
    required this.humidityPct,
    required this.windSpeedKmh,
    required this.weatherCode,
    this.apparentTemperatureC,
    this.precipitationMm = 0,
    this.windDirectionDeg,
  });

  final GeoLocation location;
  final DateTime observedAt;
  final double temperatureC;
  final double? apparentTemperatureC;
  final int humidityPct;
  final double windSpeedKmh;
  final int? windDirectionDeg;
  final double precipitationMm;
  final int weatherCode;
}

class DailyForecastDay {
  const DailyForecastDay({
    required this.date,
    required this.weatherCode,
    required this.tempMaxC,
    required this.tempMinC,
    this.precipitationSumMm = 0,
    this.precipitationProbabilityMaxPct,
  });

  final DateTime date;
  final int weatherCode;
  final double tempMaxC;
  final double tempMinC;
  final double precipitationSumMm;
  final int? precipitationProbabilityMaxPct;
}

class DailyForecastSnapshot {
  const DailyForecastSnapshot({
    required this.location,
    required this.days,
  });

  final GeoLocation location;
  final List<DailyForecastDay> days;
}

class AirQualitySnapshot {
  const AirQualitySnapshot({
    required this.location,
    required this.observedAt,
    this.usAqi,
    this.europeanAqi,
    this.pm25,
    this.pm10,
    this.ozone,
    this.nitrogenDioxide,
  });

  final GeoLocation location;
  final DateTime observedAt;
  final int? usAqi;
  final int? europeanAqi;
  final double? pm25;
  final double? pm10;
  final double? ozone;
  final double? nitrogenDioxide;
}

class HourlyAirQualityPoint {
  const HourlyAirQualityPoint({
    required this.time,
    this.usAqi,
    this.pm25,
    this.pm10,
    this.ozone,
  });

  final DateTime time;
  final int? usAqi;
  final double? pm25;
  final double? pm10;
  final double? ozone;
}

class DailyAirQualityDay {
  const DailyAirQualityDay({
    required this.date,
    required this.displayAqi,
    this.maxUsAqi,
  });

  final DateTime date;
  /// 逐日卡片展示用 AQI（今天用当前值，其余用当日最高）。
  final int? displayAqi;
  final int? maxUsAqi;
}

class AirQualityForecastSnapshot {
  const AirQualityForecastSnapshot({
    required this.location,
    required this.current,
    required this.days,
    required this.points,
    this.focusDayIndex = 0,
  });

  final GeoLocation location;
  final AirQualitySnapshot current;
  final List<DailyAirQualityDay> days;
  final List<HourlyAirQualityPoint> points;
  /// Which day in [days] the user asked about (0=today, 1=tomorrow, …).
  final int focusDayIndex;

  AirQualityForecastSnapshot trimmedToDays(int maxDays, {int? focusDayIndex}) {
    if (days.length <= maxDays && focusDayIndex == null) return this;
    final trimmedDays = days.take(maxDays).toList();
    if (trimmedDays.isEmpty) return this;
    final last = trimmedDays.last.date;
    final trimmedPoints = points.where((p) {
      final d = DateTime(p.time.year, p.time.month, p.time.day);
      final end = DateTime(last.year, last.month, last.day);
      return !d.isAfter(end);
    }).toList();
    final focus = focusDayIndex ?? this.focusDayIndex;
    return AirQualityForecastSnapshot(
      location: location,
      current: current,
      days: trimmedDays,
      points: trimmedPoints,
      focusDayIndex: focus.clamp(0, trimmedDays.length - 1),
    );
  }
}

class HourlyForecastPoint {
  const HourlyForecastPoint({
    required this.time,
    required this.temperatureC,
    required this.humidityPct,
    required this.windSpeedKmh,
    required this.weatherCode,
    this.precipitationProbabilityPct,
    this.precipitationMm = 0,
    this.windGustKmh = 0,
    this.windDirectionDeg,
    this.cloudCoverPct,
    this.cloudCoverLowPct,
  });

  final DateTime time;
  final double temperatureC;
  final int humidityPct;
  final double windSpeedKmh;
  final int weatherCode;
  final int? precipitationProbabilityPct;
  final double precipitationMm;
  final double windGustKmh;
  final int? windDirectionDeg;
  final int? cloudCoverPct;
  final int? cloudCoverLowPct;

  /// 云量显示：API 百分比 ÷ 10 四舍五入（68% → 7）。
  int? get cloudCoverOkta => cloudCoverPct == null ? null : (cloudCoverPct! / 10).round();

  int? get cloudCoverLowOkta => cloudCoverLowPct == null ? null : (cloudCoverLowPct! / 10).round();

  double get windSpeedMs => windSpeedKmh / 3.6;

  double get windGustMs => windGustKmh / 3.6;
}

class HourlyForecastSnapshot {
  const HourlyForecastSnapshot({
    required this.location,
    required this.points,
  });

  final GeoLocation location;
  final List<HourlyForecastPoint> points;
}
