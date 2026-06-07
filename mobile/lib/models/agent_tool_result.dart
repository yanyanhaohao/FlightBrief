import 'open_meteo_models.dart';

class ToolObservation {
  const ToolObservation({
    required this.text,
    this.currentWeather,
    this.dailyForecast,
    this.hourlyForecast,
    this.airQuality,
    this.airQualityForecast,
  });

  final String text;
  final CurrentWeatherSnapshot? currentWeather;
  final DailyForecastSnapshot? dailyForecast;
  final HourlyForecastSnapshot? hourlyForecast;
  final AirQualitySnapshot? airQuality;
  final AirQualityForecastSnapshot? airQualityForecast;
}
