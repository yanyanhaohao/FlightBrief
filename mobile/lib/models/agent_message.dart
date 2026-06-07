import 'open_meteo_models.dart';

enum AgentMessageKind {
  user,
  thinking,
  action,
  output,
  error,
}

class AgentMessage {
  const AgentMessage({
    required this.id,
    required this.kind,
    required this.text,
    this.toolName,
    this.toolArgs,
    this.currentWeather,
    this.dailyForecast,
    this.hourlyForecast,
    this.airQuality,
    this.airQualityForecast,
  });

  final String id;
  final AgentMessageKind kind;
  final String text;
  final String? toolName;
  final Map<String, dynamic>? toolArgs;
  final CurrentWeatherSnapshot? currentWeather;
  final DailyForecastSnapshot? dailyForecast;
  final HourlyForecastSnapshot? hourlyForecast;
  final AirQualitySnapshot? airQuality;
  final AirQualityForecastSnapshot? airQualityForecast;

  bool get hasStructuredCards =>
      currentWeather != null ||
      dailyForecast != null ||
      hourlyForecast != null ||
      airQuality != null ||
      airQualityForecast != null;
}
