import 'package:flutter/material.dart';

import '../content/flight_category_help.dart';
import '../content/weather_term_help.dart';
import '../l10n/app_strings.dart';
import '../models/weather_models.dart';
import '../services/favorites_store.dart';
import '../services/taf_narrator.dart';
import '../widgets/labeled_row.dart';

class WeatherResultScreen extends StatefulWidget {
  const WeatherResultScreen({
    super.key,
    required this.icao,
    required this.bundle,
    required this.favoritesStore,
    this.resolveNote,
    this.onFavoritesChanged,
  });

  final String icao;
  final WeatherBundle bundle;
  final FavoritesStore favoritesStore;
  final String? resolveNote;
  final VoidCallback? onFavoritesChanged;

  @override
  State<WeatherResultScreen> createState() => _WeatherResultScreenState();
}

class _WeatherResultScreenState extends State<WeatherResultScreen> {
  bool _isFavorite = false;
  bool _loadingFavorite = true;

  @override
  void initState() {
    super.initState();
    _refreshFavoriteState();
  }

  static String? _labelFromResolveNote(String? note) {
    if (note == null || note.isEmpty) return null;
    const prefixes = ['已识别：', '已选择：', 'Identified: ', 'Selected: '];
    for (final p in prefixes) {
      if (note.startsWith(p)) return note.substring(p.length).trim();
    }
    return note.trim();
  }

  Future<void> _refreshFavoriteState() async {
    try {
      final items = await widget.favoritesStore.list();
      if (mounted) {
        setState(() {
          _isFavorite = items.any((f) => f.icao == widget.icao.toUpperCase());
          _loadingFavorite = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingFavorite = false);
    }
  }

  Future<void> _toggleFavorite() async {
    final l = L10n.of(context);
    final icao = widget.icao.toUpperCase();
    final wasFavorite = _isFavorite;
    try {
      if (wasFavorite) {
        await widget.favoritesStore.remove(icao);
      } else {
        final label = _labelFromResolveNote(widget.resolveNote) ?? icao;
        await widget.favoritesStore.add(icao, label: label);
      }
      await _refreshFavoriteState();
      widget.onFavoritesChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(wasFavorite ? l.favoriteRemoved : l.favoriteAdded)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final bundle = widget.bundle;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.airportWxTitle(widget.icao.toUpperCase())),
        actions: [
          if (!_loadingFavorite)
            IconButton(
              onPressed: _toggleFavorite,
              tooltip: _isFavorite ? l.removeFavorite : l.addFavorite,
              icon: Icon(
                _isFavorite ? Icons.star : Icons.star_border,
                color: Colors.amber.shade700,
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.resolveNote != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                widget.resolveNote!,
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
          Text(
            l.awcLocalDecodeNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          if (bundle.metar != null) _MetarCard(m: bundle.metar!, l: l),
          if (bundle.taf != null) ...[
            const SizedBox(height: 16),
            _TafCard(t: bundle.taf!, l: l),
          ],
          if (bundle.metar == null && bundle.taf == null)
            Text(l.noMetarTaf, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _MetarCard extends StatelessWidget {
  const _MetarCard({required this.m, required this.l});
  final DecodedMetar m;
  final AppStrings l;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('METAR · ${m.icao}', style: Theme.of(context).textTheme.titleLarge),
            Text('${l.obsTime} ${m.obsTime}', style: Theme.of(context).textTheme.bodySmall),
            const Divider(height: 24),
            _row(l.wind, m.wind),
            _wxRow(context, l.visibility, m.visibility),
            _row(l.weather, m.weather),
            _wxRow(context, l.clouds, m.clouds),
            _row(l.tempDew, '${m.temperature} / ${m.dewpoint}'),
            _row(l.altimeter, m.altimeter),
            if (m.trend.isNotEmpty) _row(l.trend, l.trendExplain(m.trend)),
            LabeledRow(
              label: l.flightRules,
              value: m.flightRules,
              onHelp: () => FlightCategoryHelp.show(context),
              helpTooltip: l.flightCategoryHelp,
            ),
            const SizedBox(height: 12),
            ExpansionTile(title: Text(l.rawReport), children: [SelectableText(m.raw)]),
          ],
        ),
      ),
    );
  }
}

class _TafCard extends StatelessWidget {
  const _TafCard({required this.t, required this.l});
  final DecodedTaf t;
  final AppStrings l;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TAF · ${t.icao}', style: Theme.of(context).textTheme.titleLarge),
            Text('${l.issueTime} ${t.issueTime}', style: Theme.of(context).textTheme.bodySmall),
            Text('VALID ${t.validFrom} — ${t.validTo}', style: Theme.of(context).textTheme.bodySmall),
            const Divider(height: 24),
            _row(l.baseWind, t.wind),
            _wxRow(context, l.visibility, t.visibility),
            _row(l.weather, t.weather),
            _wxRow(context, l.clouds, t.clouds),
            if (t.changeGroups.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(l.changeGroups, style: Theme.of(context).textTheme.titleSmall),
              ...t.changeGroups.map(
                (g) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '• ${TafNarrator.narrate(g, l)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            ExpansionTile(title: Text(l.rawReport), children: [SelectableText(t.raw)]),
          ],
        ),
      ),
    );
  }
}

bool _isCavok(String value) => value.trim().toUpperCase() == 'CAVOK';

Widget _wxRow(BuildContext context, String label, String value) {
  if (_isCavok(value)) {
    return LabeledRow(
      label: label,
      value: value,
      onHelp: () => WeatherTermHelp.showCavok(context),
      helpTooltip: L10n.of(context).cavokHelpTitle,
    );
  }
  return _row(label, value);
}

Widget _row(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 88, child: Text(label, style: const TextStyle(color: Colors.black54))),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
