import 'package:flutter/material.dart';

import '../models/open_meteo_models.dart';
import '../screens/agent_windy_forecast_screen.dart';
import 'agent_windy_forecast_panel.dart';

class AgentForecastSwipeCard extends StatelessWidget {
  const AgentForecastSwipeCard({
    super.key,
    required this.daily,
    required this.hourly,
    required this.english,
    required this.shell,
  });

  final DailyForecastSnapshot daily;
  final HourlyForecastSnapshot hourly;
  final bool english;
  final Widget Function(Widget child) shell;

  @override
  Widget build(BuildContext context) {
    return shell(
      WindyForecastPanel(
        daily: daily,
        hourly: hourly,
        english: english,
        onFullscreen: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AgentWindyForecastScreen(
                daily: daily,
                hourly: hourly,
                english: english,
              ),
            ),
          );
        },
      ),
    );
  }
}
