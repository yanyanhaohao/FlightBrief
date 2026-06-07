import 'package:flutter/material.dart';

import '../models/open_meteo_models.dart';
import '../screens/agent_aqi_forecast_screen.dart';
import 'agent_windy_aqi_panel.dart';

class AgentAqiForecastSwipeCard extends StatelessWidget {
  const AgentAqiForecastSwipeCard({
    super.key,
    required this.forecast,
    required this.english,
    required this.shell,
  });

  final AirQualityForecastSnapshot forecast;
  final bool english;
  final Widget Function(Widget child) shell;

  @override
  Widget build(BuildContext context) {
    return shell(
      WindyAqiForecastPanel(
        forecast: forecast,
        english: english,
        onFullscreen: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AgentAqiForecastScreen(
                forecast: forecast,
                english: english,
              ),
            ),
          );
        },
      ),
    );
  }
}
