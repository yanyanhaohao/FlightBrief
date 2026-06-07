import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/open_meteo_models.dart';
import '../widgets/agent_windy_aqi_panel.dart';

class AgentAqiForecastScreen extends StatelessWidget {
  const AgentAqiForecastScreen({
    super.key,
    required this.forecast,
    required this.english,
  });

  final AirQualityForecastSnapshot forecast;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.agentCardAqiTitle),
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
            WindyAqiForecastPanel(
              forecast: forecast,
              english: english,
              expanded: true,
            ),
          ],
        ),
      ),
    );
  }
}
