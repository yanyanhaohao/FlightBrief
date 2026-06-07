import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/open_meteo_models.dart';
import '../widgets/agent_windy_forecast_panel.dart';

class AgentWindyForecastScreen extends StatelessWidget {
  const AgentWindyForecastScreen({
    super.key,
    required this.daily,
    required this.hourly,
    required this.english,
  });

  final DailyForecastSnapshot daily;
  final HourlyForecastSnapshot hourly;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.agentCardForecastTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.agentChartFullscreenHint,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            WindyForecastPanel(
              daily: daily,
              hourly: hourly,
              english: english,
              expanded: true,
            ),
          ],
        ),
      ),
    );
  }
}
