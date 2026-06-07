import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/open_meteo_models.dart';
import '../services/open_meteo_client.dart';
import '../utils/aqi_display.dart';
import 'agent_aqi_forecast_card.dart';
import 'agent_forecast_swipe_card.dart';

class AgentResultCards extends StatelessWidget {
  const AgentResultCards({
    super.key,
    this.currentWeather,
    this.dailyForecast,
    this.hourlyForecast,
    this.airQuality,
    this.airQualityForecast,
    this.summary,
    required this.english,
  });

  final CurrentWeatherSnapshot? currentWeather;
  final DailyForecastSnapshot? dailyForecast;
  final HourlyForecastSnapshot? hourlyForecast;
  final AirQualitySnapshot? airQuality;
  final AirQualityForecastSnapshot? airQualityForecast;
  final String? summary;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cards = <Widget>[];

    if (currentWeather != null) {
      cards.add(_CurrentWeatherCard(data: currentWeather!, english: english));
    }
    if (airQualityForecast != null && airQualityForecast!.points.isNotEmpty) {
      cards.add(
        AgentAqiForecastSwipeCard(
          forecast: airQualityForecast!,
          english: english,
          shell: (child) => _CardShell(child: child),
        ),
      );
    } else if (airQuality != null) {
      cards.add(_AirQualityCard(data: airQuality!, english: english));
    }
    if (dailyForecast != null) {
      if (hourlyForecast != null && hourlyForecast!.points.isNotEmpty) {
        cards.add(
          AgentForecastSwipeCard(
            daily: dailyForecast!,
            hourly: hourlyForecast!,
            english: english,
            shell: (child) => _CardShell(child: child),
          ),
        );
      } else {
        cards.add(_DailyForecastCard(data: dailyForecast!, english: english));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...cards.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: c,
          ),
        ),
        if (summary != null && summary!.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            summary!.trim(),
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
            theme.colorScheme.surfaceContainerHighest,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: child,
    );
  }
}

class _CurrentWeatherCard extends StatelessWidget {
  const _CurrentWeatherCard({required this.data, required this.english});

  final CurrentWeatherSnapshot data;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = L10n.of(context);
    final desc = OpenMeteoClient.weatherCodeLabel(data.weatherCode, english: english);
    final emoji = OpenMeteoClient.weatherEmoji(data.weatherCode);

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.location.label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 42)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${data.temperatureC.toStringAsFixed(1)}°C',
                      style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(desc, style: theme.textTheme.titleMedium),
                    if (data.apparentTemperatureC != null)
                      Text(
                        l.agentCardFeelsLike(data.apparentTemperatureC!.toStringAsFixed(1)),
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _MetricChip(icon: Icons.water_drop_outlined, label: l.agentCardHumidity('${data.humidityPct}%')),
              _MetricChip(
                icon: Icons.air,
                label: l.agentCardWind(
                  data.windSpeedKmh.toStringAsFixed(1),
                  _windDir(data.windDirectionDeg, english),
                ),
              ),
              if (data.precipitationMm > 0)
                _MetricChip(
                  icon: Icons.grain,
                  label: l.agentCardPrecip(data.precipitationMm.toStringAsFixed(1)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AirQualityCard extends StatelessWidget {
  const _AirQualityCard({required this.data, required this.english});

  final AirQualitySnapshot data;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = L10n.of(context);
    final aqi = data.usAqi;
    final level = aqi != null ? OpenMeteoClient.usAqiLabel(aqi, english: english) : null;
    final color = aqiColor(aqi);

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.location.label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          if (aqi != null) ...[
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Text(
                    '$aqi',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.agentCardAqiTitle, style: theme.textTheme.titleMedium),
                      if (level != null) Text(level, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (aqi.clamp(0, 300)) / 300,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: color,
              ),
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              if (data.pm25 != null)
                _MetricChip(icon: Icons.blur_on, label: 'PM2.5 ${data.pm25!.toStringAsFixed(1)}'),
              if (data.pm10 != null)
                _MetricChip(icon: Icons.blur_circular, label: 'PM10 ${data.pm10!.toStringAsFixed(1)}'),
              if (data.ozone != null)
                _MetricChip(icon: Icons.wb_sunny_outlined, label: 'O₃ ${data.ozone!.toStringAsFixed(1)}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyForecastCard extends StatelessWidget {
  const _DailyForecastCard({required this.data, required this.english});

  final DailyForecastSnapshot data;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = L10n.of(context);

    return _CardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(data.location.label, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l.agentCardForecastTitle, style: theme.textTheme.labelLarge),
          const SizedBox(height: 10),
          ...data.days.map((day) {
            final dateLabel = english
                ? '${day.date.month}/${day.date.day}'
                : '${day.date.month}月${day.date.day}日';
            final desc = OpenMeteoClient.weatherCodeLabel(day.weatherCode, english: english);
            final prob = day.precipitationProbabilityMaxPct;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    child: Text(
                      dateLabel,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.visible,
                      softWrap: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(OpenMeteoClient.weatherEmoji(day.weatherCode), style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(desc, style: theme.textTheme.bodyMedium)),
                  Text(
                    '${day.tempMinC.toStringAsFixed(0)}–${day.tempMaxC.toStringAsFixed(0)}°C',
                    style: theme.textTheme.titleSmall,
                  ),
                  if (prob != null) ...[
                    const SizedBox(width: 8),
                    Text('$prob%', style: theme.textTheme.bodySmall),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

String _windDir(int? deg, bool english) {
  if (deg == null) return '';
  const zh = ['北', '东北', '东', '东南', '南', '西南', '西', '西北'];
  const en = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final labels = english ? en : zh;
  final idx = ((deg + 22.5) % 360 / 45).floor();
  return labels[idx];
}
