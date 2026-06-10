import 'dart:async';

import 'package:flutter/material.dart';

import '../models/custom_route_template.dart';
import '../models/favorite.dart';
import '../l10n/app_strings.dart';
import '../services/locale_service.dart';
import '../models/saved_route.dart';
import '../models/sigmet_models.dart';
import '../services/airport_resolver.dart';
import '../services/auth_api.dart';
import '../services/awc_client.dart';
import '../services/favorites_store.dart';
import '../services/saved_routes_store.dart';
import '../services/weather_alert_service.dart';
import '../services/custom_route_store.dart';
import '../services/route_point_resolver.dart';
import '../widgets/airport_autocomplete_field.dart';
import '../widgets/route_point_search_field.dart';
import 'import_route_config_screen.dart';
import '../services/agent_settings_store.dart';
import '../services/app_local_store.dart';
import 'agent_chat_screen.dart';
import '../widgets/agent_intro_dialog.dart';
import 'favorites_screen.dart';
import 'saved_routes_screen.dart';
import 'sigmet_result_screen.dart';
import 'weather_result_screen.dart';

class QueryScreen extends StatefulWidget {
  const QueryScreen({super.key, this.auth, this.guestMode = false, this.onLogout})
      : assert(guestMode || auth != null, 'auth required when not guest');

  final AuthApi? auth;
  final bool guestMode;
  final VoidCallback? onLogout;

  @override
  State<QueryScreen> createState() => _QueryScreenState();
}

class _QueryScreenState extends State<QueryScreen> with WidgetsBindingObserver {
  final _icao = TextEditingController();
  final _routeSearch = TextEditingController();
  final _awc = AwcClient();
  final _routeResolver = RoutePointResolver();
  late final FavoritesStore _favoritesStore = FavoritesStore(auth: widget.guestMode ? null : widget.auth);
  final _savedRoutesStore = SavedRoutesStore();

  bool _metarLoading = false;
  bool _routeBusy = false;
  String? _metarError;
  String? _metarInfo;

  List<FavoriteAirport> _favorites = [];
  List<SavedRoute> _savedRoutes = [];
  List<CustomRouteTemplate> _configRoutes = [];
  String _username = '';
  Timer? _alertTimer;

  final List<RouteWaypoint> _routeWaypoints = [];
  double _corridorNm = 50;
  String? _routeError;

  static const _maxRoutePoints = 20;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUser();
    _loadFavorites();
    _loadSavedRoutes();
    _loadConfigRoutes();
    _alertTimer = Timer.periodic(const Duration(minutes: 5), (_) => _runWeatherAlertCheck());
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _icao.dispose();
    _routeSearch.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _runWeatherAlertCheck();
    }
  }

  Future<void> _runWeatherAlertCheck() async {
    if (_favorites.isEmpty) return;
    try {
      await WeatherAlertService.instance.checkFavorites(favorites: _favorites);
    } catch (_) {}
  }

  Future<void> _loadFavorites() async {
    try {
      final items = await _favoritesStore.list();
      if (mounted) setState(() => _favorites = items);
      await _runWeatherAlertCheck();
    } catch (_) {}
  }

  Future<void> _loadSavedRoutes() async {
    try {
      final items = await _savedRoutesStore.list();
      if (mounted) setState(() => _savedRoutes = items);
    } catch (_) {}
  }

  Future<void> _loadUser() async {
    if (widget.guestMode || widget.auth == null) return;
    try {
      final me = await widget.auth!.me();
      setState(() => _username = me['username']?.toString() ?? '');
    } catch (_) {}
  }

  Future<void> _queryMetar() async {
    setState(() {
      _metarLoading = true;
      _metarError = null;
      _metarInfo = null;
    });
    try {
      final outcome = await AirportResolver.search(_icao.text, L10n.of(context));
      if (outcome.isResolved) {
        await _openWeatherResult(outcome.icao!, resolveNote: outcome.note, entry: outcome.entry);
      } else if (outcome.isAmbiguous) {
        setState(() => _metarInfo = outcome.message);
      } else {
        setState(() => _metarError = outcome.message);
      }
    } catch (e) {
      setState(() => _metarError = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _metarLoading = false);
    }
  }

  Future<void> _queryMetarFromEntry(AirportEntry entry) async {
    setState(() {
      _metarLoading = true;
      _metarError = null;
      _metarInfo = null;
    });
    try {
      final l = L10n.of(context);
      final query = _icao.text.trim();
      final note = l.selectedNote(AirportResolver.displayLabel(entry, query: query, preferEnglish: l.isEn));
      await _openWeatherResult(entry.icao, resolveNote: note, entry: entry);
    } catch (e) {
      setState(() => _metarError = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _metarLoading = false);
    }
  }

  Future<void> _openWeatherResult(String icao, {String? resolveNote, AirportEntry? entry}) async {
    final l = L10n.of(context);
    final fetched = await _awc.fetchByIcao(icao, resolveNote: resolveNote, l: l, entry: entry);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => WeatherResultScreen(
          icao: icao.toUpperCase(),
          bundle: fetched.bundle,
          resolveNote: fetched.resolveNote ?? resolveNote,
          favoritesStore: _favoritesStore,
          onFavoritesChanged: _loadFavorites,
        ),
      ),
    );
    if (mounted) _icao.clear();
  }

  Future<void> _queryFavorite(FavoriteAirport fav) async {
    setState(() {
      _metarLoading = true;
      _metarError = null;
      _metarInfo = null;
    });
    _icao.text = fav.label.isNotEmpty ? fav.label : fav.icao;
    try {
      final l = L10n.of(context);
      final note = fav.label.isNotEmpty ? l.selectedNote(fav.label) : l.selectedNote(fav.icao);
      await _openWeatherResult(fav.icao, resolveNote: note);
    } catch (e) {
      setState(() => _metarError = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _metarLoading = false);
    }
  }

  Future<void> _loadConfigRoutes() async {
    try {
      await RouteCustomData.waypoints.reload();
      await RouteCustomData.routes.reload();
      final items = await RouteCustomData.routes.list();
      if (mounted) setState(() => _configRoutes = items);
    } catch (_) {}
  }

  Future<void> _openImportConfig() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const ImportRouteConfigScreen()),
    );
    if (changed == true) await _loadConfigRoutes();
  }

  Future<void> _loadConfigRoute(CustomRouteTemplate template) async {
    final l = L10n.of(context);
    setState(() {
      _routeBusy = true;
      _routeError = null;
    });
    try {
      final r = await _routeResolver.resolveRouteTemplate(template.pointRefs, l);
      if (r.errors.isNotEmpty) {
        setState(() => _routeError = l.routeTemplateResolveFailed(r.errors.join(', ')));
        return;
      }
      setState(() {
        _routeWaypoints
          ..clear()
          ..addAll(r.waypoints);
      });
    } finally {
      if (mounted) setState(() => _routeBusy = false);
    }
  }

  Future<void> _addRoutePoint(RoutePointOption option) async {
    final l = L10n.of(context);
    if (_routeWaypoints.length >= _maxRoutePoints) {
      setState(() => _routeError = l.maxRoutePointsN(_maxRoutePoints));
      return;
    }
    setState(() {
      _routeBusy = true;
      _routeError = null;
    });
    try {
      final wp = await _routeResolver.resolveOption(option, l);
      if (!mounted) return;
      if (wp == null) {
        setState(() => _routeError = l.coordsFetchFailed(option.code(l)));
        return;
      }
      if (_routeWaypoints.any((w) => w.icao == wp.icao)) {
        setState(() => _routeError = l.pointAlreadyOnRoute);
        return;
      }
      setState(() => _routeWaypoints.add(wp));
    } finally {
      if (mounted) setState(() => _routeBusy = false);
    }
  }

  void _removeRouteWaypoint(int index) {
    setState(() => _routeWaypoints.removeAt(index));
  }

  void _loadSavedRoute(SavedRoute route) {
    setState(() {
      _routeWaypoints
        ..clear()
        ..addAll(route.waypoints);
      _corridorNm = route.corridorNm;
      _routeError = null;
    });
  }

  bool get _currentRouteSaved =>
      _savedRoutesStore.matchesSaved(_savedRoutes, _routeWaypoints);

  Future<void> _toggleSaveCurrentRoute() async {
    final l = L10n.of(context);
    if (_routeWaypoints.length < 2) {
      setState(() => _routeError = l.needTwoWaypointsToSave);
      return;
    }
    try {
      final wasSaved = _currentRouteSaved;
      if (wasSaved) {
        final summary = _routeWaypoints.map((w) => w.icao).join(' → ');
        for (final r in _savedRoutes.where((r) => r.summary == summary)) {
          await _savedRoutesStore.remove(r.id);
        }
      } else {
        await _savedRoutesStore.add(waypoints: _routeWaypoints, corridorNm: _corridorNm);
      }
      await _loadSavedRoutes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(wasSaved ? l.routeUnsaved : l.routeSaved)),
        );
      }
    } catch (e) {
      setState(() => _routeError = _friendlyError(e));
    }
  }

  Future<void> _querySigmet() async {
    final l = L10n.of(context);
    if (_routeWaypoints.length < 2) {
      setState(() => _routeError = l.needTwoWaypointsToQuery);
      return;
    }
    setState(() {
      _routeBusy = true;
      _routeError = null;
    });
    try {
      final label = _routeWaypoints.map((w) => w.icao).join(' → ');
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SigmetResultScreen(
            waypoints: List.from(_routeWaypoints),
            corridorNm: _corridorNm,
            routeLabel: label,
            savedRoutesStore: _savedRoutesStore,
            onRoutesChanged: _loadSavedRoutes,
          ),
        ),
      );
      await _loadSavedRoutes();
    } finally {
      if (mounted) setState(() => _routeBusy = false);
    }
  }

  void _openFavorites() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => FavoritesScreen(favorites: _favoritesStore, onChanged: _loadFavorites),
          ),
        )
        .then((_) => _loadFavorites());
  }

  void _openSavedRoutes() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => SavedRoutesScreen(routes: _savedRoutesStore, onChanged: _loadSavedRoutes),
          ),
        )
        .then((_) => _loadSavedRoutes());
  }

  String _friendlyError(Object e) => LocaleService.instance.strings.friendlyError(e);

  Future<void> _logout() async {
    if (widget.guestMode || widget.auth == null) return;
    await widget.auth!.logout();
    widget.onLogout?.call();
  }

  Future<void> _openAgentChat() async {
    final settings = await AgentSettingsStore.instance.load();
    final dismissed = await AppLocalStore.instance.loadAgentIntroPromptDismissed();
    if (!settings.hasApiKey && !dismissed && mounted) {
      await showAgentIntroDialog(context);
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AgentChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = L10n.of(context);
    final routeSaved = _currentRouteSaved;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.appName),
        actions: [
          IconButton(
            onPressed: _openAgentChat,
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: l.agentOpen,
          ),
          TextButton(
            onPressed: () => LocaleService.instance.toggleLanguage(),
            child: Text(l.isEn ? l.languageSwitchToZh : l.languageSwitchToEn),
          ),
          IconButton(onPressed: _openFavorites, icon: const Icon(Icons.star_outline), tooltip: l.favorites),
          if (!widget.guestMode && _username.isNotEmpty)
            Center(child: Padding(padding: const EdgeInsets.only(right: 8), child: Text(_username))),
          if (!widget.guestMode)
            IconButton(onPressed: _logout, icon: const Icon(Icons.logout), tooltip: l.logout),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(title: l.sectionAirportWx),
          if (_favorites.isNotEmpty) ...[
            Row(
              children: [
                Text(l.myFavorites, style: theme.textTheme.titleSmall),
                const Spacer(),
                TextButton(onPressed: _openFavorites, child: Text(l.manage)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _favorites
                  .map(
                    (f) => ActionChip(
                      avatar: const Icon(Icons.flight, size: 18),
                      label: Text(f.label.isNotEmpty ? f.label : f.icao),
                      onPressed: _metarLoading ? null : () => _queryFavorite(f),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
          AirportAutocompleteField(
            controller: _icao,
            enabled: !_metarLoading,
            busy: _metarLoading,
            decoration: InputDecoration(
              labelText: l.icaoOrNameLabel,
              hintText: l.icaoOrNameHint,
              border: const OutlineInputBorder(),
            ),
            onSelected: _queryMetarFromEntry,
            onSubmitted: _queryMetar,
          ),
          const SizedBox(height: 8),
          ...AirportResolver.hintExamples(l).map((h) => Text(h, style: theme.textTheme.bodySmall)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _metarLoading ? null : _queryMetar,
            icon: _metarLoading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search),
            label: Text(l.queryAirportWx),
          ),
          if (_metarError != null) ...[
            const SizedBox(height: 12),
            Text(_metarError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          if (_metarInfo != null) ...[
            const SizedBox(height: 12),
            Text(_metarInfo!, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 28),
          const Divider(height: 32),
          _SectionHeader(title: l.sectionRouteWx),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _routeBusy ? null : _openImportConfig,
              icon: const Icon(Icons.upload_file, size: 18),
              label: Text(l.importConfig),
            ),
          ),
          if (_configRoutes.isNotEmpty) ...[
            Text(l.configRoutes, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _configRoutes
                  .map(
                    (r) => ActionChip(
                      avatar: const Icon(Icons.route, size: 18),
                      label: Text(r.name.isNotEmpty ? r.name : r.id),
                      onPressed: _routeBusy ? null : () => _loadConfigRoute(r),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
          if (_savedRoutes.isNotEmpty) ...[
            Row(
              children: [
                Text(l.myRoutes, style: theme.textTheme.titleSmall),
                const Spacer(),
                TextButton(onPressed: _openSavedRoutes, child: Text(l.manage)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _savedRoutes
                  .map(
                    (r) => ActionChip(
                      avatar: const Icon(Icons.bookmark, size: 18),
                      label: Text(r.name.isNotEmpty ? r.name : r.summary),
                      onPressed: _routeBusy ? null : () => _loadSavedRoute(r),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
          ],
          Text(l.routeHelp(_maxRoutePoints), style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          if (_routeWaypoints.isEmpty)
            Text(l.noRouteWaypoints, style: theme.textTheme.bodySmall)
          else
            ...List.generate(_routeWaypoints.length, (i) {
              final w = _routeWaypoints[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    child: Icon(
                      w.icao.startsWith('@') ? Icons.place : Icons.flight,
                      size: 20,
                    ),
                  ),
                  title: Text(w.label),
                  subtitle: Text('${w.icao} · ${w.lat.toStringAsFixed(2)}°, ${w.lon.toStringAsFixed(2)}°'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _routeBusy ? null : () => _removeRouteWaypoint(i),
                  ),
                ),
              );
            }),
          if (_routeWaypoints.length < _maxRoutePoints)
            RoutePointSearchField(
              controller: _routeSearch,
              resolver: _routeResolver,
              onSelected: (option) {
                _routeSearch.clear();
                _addRoutePoint(option);
              },
              enabled: !_routeBusy,
              busy: _routeBusy,
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(l.routeBuffer(_corridorNm.round()), style: theme.textTheme.bodySmall),
              ),
              SizedBox(
                width: 160,
                child: Slider(
                  value: _corridorNm,
                  min: 10,
                  max: 100,
                  divisions: 9,
                  label: '${_corridorNm.round()}',
                  onChanged: _routeBusy ? null : (v) => setState(() => _corridorNm = v),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _routeBusy ? null : _querySigmet,
                  icon: _routeBusy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.map_outlined),
                  label: Text(l.queryRouteWx),
                ),
              ),
              if (_routeWaypoints.length >= 2) ...[
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _routeBusy ? null : _toggleSaveCurrentRoute,
                  tooltip: routeSaved ? l.unsaveRoute : l.saveRoute,
                  icon: Icon(routeSaved ? Icons.bookmark : Icons.bookmark_border),
                ),
              ],
            ],
          ),
          if (_routeError != null) ...[
            const SizedBox(height: 8),
            Text(_routeError!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 8),
          Text(l.routeDataNote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
