import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/favorite.dart';
import '../services/airport_resolver.dart';
import '../services/app_local_store.dart';
import '../services/favorites_store.dart';
import '../services/weather_alert_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, required this.favorites, this.onChanged});

  final FavoritesStore favorites;
  final VoidCallback? onChanged;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _input = TextEditingController();
  bool _loading = true;
  bool _adding = false;
  String? _error;
  String? _info;
  List<FavoriteAirport> _items = [];
  List<AirportEntry>? _candidates;
  bool _alertsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadAlertSetting();
    _reload();
  }

  Future<void> _loadAlertSetting() async {
    final enabled = await AppLocalStore.instance.weatherAlertsEnabled();
    if (mounted) setState(() => _alertsEnabled = enabled);
  }

  Future<void> _setAlertsEnabled(bool value) async {
    final l = L10n.of(context);
    if (value) {
      final ok = await WeatherAlertService.instance.requestPermission();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.notificationPermissionHint)),
        );
      }
    }
    await AppLocalStore.instance.setWeatherAlertsEnabled(value);
    if (value) {
      await WeatherAlertService.instance.checkFavorites(favorites: _items);
    }
    if (mounted) setState(() => _alertsEnabled = value);
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.favorites.list();
      setState(() => _items = items);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final l = L10n.of(context);
    setState(() {
      _adding = true;
      _error = null;
      _info = null;
      _candidates = null;
    });
    try {
      final outcome = await AirportResolver.search(_input.text, l);
      if (outcome.isResolved) {
        await _saveFavorite(outcome.icao!, outcome.entry);
      } else if (outcome.isAmbiguous) {
        setState(() {
          _info = outcome.message;
          _candidates = outcome.candidates;
        });
      } else {
        setState(() => _error = outcome.message);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  Future<void> _saveFavorite(String icao, AirportEntry? entry) async {
    final l = L10n.of(context);
    final label = entry != null ? AirportResolver.displayLabel(entry, query: _input.text.trim()) : icao;
    await widget.favorites.add(icao, label: label);
    _input.clear();
    await _reload();
    widget.onChanged?.call();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.favoriteAddedLabel(label))));
    }
  }

  Future<void> _remove(FavoriteAirport fav) async {
    try {
      await widget.favorites.remove(fav.icao);
      await _reload();
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.favoritesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.favorites.isGuest)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l.favoritesLocalNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          SwitchListTile(
            title: Text(l.weatherAlerts),
            subtitle: Text(l.weatherAlertsDesc),
            value: _alertsEnabled,
            onChanged: _adding ? null : _setAlertsEnabled,
          ),
          const Divider(),
          TextField(
            controller: _input,
            decoration: InputDecoration(
              labelText: l.addFavoriteField,
              hintText: l.icaoOrNameHint,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _add(),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _adding ? null : _add,
            icon: _adding
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add),
            label: Text(l.addToFavoritesList),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (_info != null) ...[
            const SizedBox(height: 12),
            Text(_info!, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600)),
          ],
          if (_candidates != null) ...[
            const SizedBox(height: 8),
            ..._candidates!.map(
              (a) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(AirportResolver.displayLabel(a, query: _input.text.trim())),
                  subtitle: Text(AirportResolver.displaySubtitle(a)),
                  trailing: const Icon(Icons.add_circle_outline),
                  onTap: _adding ? null : () => _saveFavorite(a.icao, a),
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(l.myFavorites, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_items.isEmpty)
            Text(l.noFavorites, style: Theme.of(context).textTheme.bodyMedium)
          else
            ..._items.map(
              (f) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.star, color: Colors.amber),
                  title: Text(f.label.isNotEmpty ? f.label : f.icao),
                  subtitle: Text(f.icao),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l.removeFavorite,
                    onPressed: () => _remove(f),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
