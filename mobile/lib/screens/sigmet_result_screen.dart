import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../l10n/app_strings.dart';
import '../models/pirep_models.dart';
import '../models/sigmet_models.dart';
import '../services/locale_service.dart';
import '../services/pirep_client.dart';
import '../services/pirep_decoder.dart';
import '../services/pirep_layout.dart';
import '../services/route_sigmet_matcher.dart';
import '../services/saved_routes_store.dart';
import '../services/sigmet_client.dart';
import '../services/sigmet_decoder.dart';
import '../widgets/route_query_plane_layer.dart';
import '../widgets/sigmet_basemap_layer.dart';

const _selectedFill = Color(0xFFFFF9C4);
const _markerTapRadiusPx = 56.0;

class SigmetResultScreen extends StatefulWidget {
  const SigmetResultScreen({
    super.key,
    required this.waypoints,
    required this.corridorNm,
    this.routeLabel,
    this.savedRoutesStore,
    this.onRoutesChanged,
  });

  final List<RouteWaypoint> waypoints;
  final double corridorNm;
  final String? routeLabel;
  final SavedRoutesStore? savedRoutesStore;
  final VoidCallback? onRoutesChanged;

  @override
  State<SigmetResultScreen> createState() => _SigmetResultScreenState();
}

class _SigmetResultScreenState extends State<SigmetResultScreen> {
  final _sigmetClient = SigmetClient();
  final _pirepClient = PirepClient();
  final _mapController = MapController();
  final _listScrollController = ScrollController();
  final _cardKeys = <GlobalKey<State<StatefulWidget>>>[];

  List<RouteSigmetMatch> _matches = [];
  List<RoutePirepMatch> _pirepMatches = [];
  List<GeoPoint> _pirepDisplayPoints = [];
  Map<int, List<int>> _pirepSiblings = {};
  bool _loading = true;
  double _queryProgress = 0;
  String _queryStatus = '';
  String? _error;
  String? _info;
  DateTime? _queriedAt;
  int? _selectedMatchIndex;
  int? _selectedPirepIndex;
  bool _routeSaved = false;

  @override
  void initState() {
    super.initState();
    _loadSavedState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitRouteOnly());
    _query();
  }

  @override
  void dispose() {
    _listScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedState() async {
    final store = widget.savedRoutesStore;
    if (store == null) return;
    final items = await store.list();
    if (mounted) {
      setState(() => _routeSaved = store.matchesSaved(items, widget.waypoints));
    }
  }

  void _syncPirepLayout() {
    final actual = _pirepMatches.map((m) => m.report.point).toList();
    _pirepDisplayPoints = PirepLayout.displayPoints(actual);
    _pirepSiblings = PirepLayout.siblingGroups(actual);
  }

  void _syncCardKeys() {
    while (_cardKeys.length < _matches.length) {
      _cardKeys.add(GlobalKey<State<StatefulWidget>>());
    }
    if (_cardKeys.length > _matches.length) {
      _cardKeys.removeRange(_matches.length, _cardKeys.length);
    }
  }

  void _selectMatch(int index) {
    if (index < 0 || index >= _matches.length) return;
    setState(() {
      _selectedMatchIndex = index;
      _selectedPirepIndex = null;
    });
    _scrollToMatch(index);
  }

  void _selectPirep(int index) {
    if (index < 0 || index >= _pirepMatches.length) return;
    setState(() {
      _selectedPirepIndex = index;
      _selectedMatchIndex = null;
    });
  }

  void _clearPirepSelection() {
    if (_selectedPirepIndex == null) return;
    setState(() => _selectedPirepIndex = null);
  }

  void _scrollToMatch(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || index >= _cardKeys.length) return;
      final ctx = _cardKeys[index].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: 0.02,
        );
      }
    });
  }

  /// Unified tap: PIREP marker → SIGMET badge → polygon → geographic proximity.
  void _onMapTap(TapPosition tapPosition, LatLng point) {
    final tap = tapPosition.relative ?? tapPosition.global;

    final pirepHit = _findPirepIndexAtScreen(tap);
    if (pirepHit != null) {
      _selectPirep(pirepHit);
      return;
    }

    if (_selectedPirepIndex != null) {
      _clearPirepSelection();
      return;
    }

    if (_matches.isEmpty) return;

    final markerHit = _findMarkerIndexAtScreen(tap);
    if (markerHit != null) {
      _selectMatch(markerHit);
      return;
    }

    final geo = GeoPoint(lat: point.latitude, lon: point.longitude);
    final polyHit = RouteSigmetMatcher.findMatchIndexAtPoint(_matches, geo);
    if (polyHit != null) {
      _selectMatch(polyHit);
      return;
    }

    final near = RouteSigmetMatcher.findNearestMatchIndex(
      _matches,
      geo,
      maxNm: _geoTapToleranceNm(),
    );
    if (near != null) _selectMatch(near);
  }

  int? _findPirepIndexAtScreen(Offset tap) {
    if (_pirepMatches.isEmpty) return null;
    final camera = _mapController.camera;
    var bestIdx = -1;
    var bestDist = _markerTapRadiusPx;
    for (var i = 0; i < _pirepMatches.length; i++) {
      final p = _pirepDisplayPoints.length > i ? _pirepDisplayPoints[i] : _pirepMatches[i].report.point;
      final screen = camera.latLngToScreenPoint(LatLng(p.lat, p.lon));
      final dx = screen.x - tap.dx;
      final dy = screen.y - tap.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = i;
      }
    }
    return bestIdx >= 0 ? bestIdx : null;
  }

  int? _findMarkerIndexAtScreen(Offset tap) {
    final camera = _mapController.camera;
    var bestIdx = -1;
    var bestDist = _markerTapRadiusPx;
    for (var i = 0; i < _matches.length; i++) {
      final c = RouteSigmetMatcher.polygonCentroid(_matches[i].sigmet.coords);
      final screen = camera.latLngToScreenPoint(LatLng(c.lat, c.lon));
      final dx = screen.x - tap.dx;
      final dy = screen.y - tap.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = i;
      }
    }
    return bestIdx >= 0 ? bestIdx : null;
  }

  double _geoTapToleranceNm() {
    final z = _mapController.camera.zoom;
    if (z >= 8) return 35;
    if (z >= 6) return 70;
    if (z >= 4) return 130;
    return 220;
  }

  Future<void> _query() async {
    final l = L10n.of(context);
    setState(() {
      _loading = true;
      _queryProgress = 0;
      _queryStatus = l.connectingAwc;
      _error = null;
      _info = null;
      _matches = [];
      _pirepMatches = [];
      _pirepDisplayPoints = [];
      _pirepSiblings = {};
      _selectedMatchIndex = null;
      _selectedPirepIndex = null;
    });
    try {
      final padNm = widget.corridorNm + 150;
      var sigProgress = 0.0;
      var pirepProgress = 0.0;

      void reportFetchProgress() {
        if (!mounted) return;
        setState(() {
          _queryProgress = (sigProgress * 0.62 + pirepProgress * 0.33).clamp(0.0, 0.95);
        });
      }

      final results = await Future.wait([
        _sigmetClient.fetchForRoute(
          widget.waypoints,
          hours: 12,
          padNm: padNm,
          l: l,
          onProgress: (fraction, message) {
            sigProgress = fraction;
            if (!mounted) return;
            setState(() {
              _queryStatus = message;
              _queryProgress = (sigProgress * 0.62 + pirepProgress * 0.33).clamp(0.0, 0.95);
            });
          },
        ),
        _pirepClient.fetchForRoute(
          widget.waypoints,
          ageHours: 6,
          padNm: padNm,
          l: l,
          onProgress: (fraction, message) {
            pirepProgress = fraction;
            if (!mounted) return;
            setState(() {
              _queryStatus = message;
              _queryProgress = (sigProgress * 0.62 + pirepProgress * 0.33).clamp(0.0, 0.95);
            });
          },
        ),
      ]);
      reportFetchProgress();

      if (!mounted) return;
      setState(() {
        _queryProgress = 0.96;
        _queryStatus = l.matchingCorridor;
      });

      final sigmets = results[0] as List<SigmetReport>;
      final pireps = results[1] as List<PirepReport>;

      final active = sigmets.where((s) => s.isActive).toList();
      final matches = RouteSigmetMatcher.match(
        waypoints: widget.waypoints,
        sigmets: active,
        corridorNm: widget.corridorNm,
      );
      final pirepMatches = RoutePirepMatcher.match(
        waypoints: widget.waypoints,
        reports: pireps,
        corridorNm: widget.corridorNm,
        maxAgeHours: 6,
      );

      setState(() {
        _queryProgress = 1.0;
        _queryStatus = l.queryComplete;
        _queriedAt = DateTime.now().toUtc();
        _matches = matches;
        _pirepMatches = pirepMatches;
        _syncPirepLayout();
        _syncCardKeys();
        _info = _buildInfoLine(l, matches.length, active.length, pirepMatches.length, pireps.length);
      });
      _fitMap();
    } catch (e) {
      setState(() => _error = LocaleService.instance.strings.friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _buildInfoLine(AppStrings l, int sigmetHits, int sigmetActive, int pirepHits, int pirepFetched) {
    final hazard = _pirepMatches.where((m) => m.report.isHazardous).length;
    final locs = PirepLayout.distinctLocationCount(_pirepMatches.map((m) => m.report.point).toList());
    return l.routeInfoLine(
      sigmetHits: sigmetHits,
      sigmetActive: sigmetActive,
      pirepHits: pirepHits,
      pirepFetched: pirepFetched,
      pirepLocs: locs,
      pirepHazard: hazard,
      bufferNm: widget.corridorNm.round(),
      pirepOverlap: pirepHits > locs,
    );
  }

  Future<void> _toggleSaveRoute() async {
    final l = L10n.of(context);
    final store = widget.savedRoutesStore;
    if (store == null) return;
    try {
      final wasSaved = _routeSaved;
      if (wasSaved) {
        final items = await store.list();
        final summary = widget.waypoints.map((w) => w.icao).join(' → ');
        for (final r in items.where((r) => r.summary == summary)) {
          await store.remove(r.id);
        }
      } else {
        await store.add(waypoints: widget.waypoints, corridorNm: widget.corridorNm);
      }
      await _loadSavedState();
      widget.onRoutesChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(wasSaved ? l.routeUnsaved : l.routeSaved)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _fitRouteOnly() {
    if (!mounted || widget.waypoints.length < 2) return;
    final points = widget.waypoints.map((w) => LatLng(w.lat, w.lon)).toList();
    _mapController.fitCamera(
      CameraFit.bounds(bounds: LatLngBounds.fromPoints(points), padding: const EdgeInsets.all(32)),
    );
  }

  void _fitMap() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final points = <LatLng>[
        ...widget.waypoints.map((w) => LatLng(w.lat, w.lon)),
        for (final m in _matches) ...m.sigmet.coords.map((c) => LatLng(c.lat, c.lon)),
        for (final p in _pirepMatches) LatLng(p.report.point.lat, p.report.point.lon),
        for (final p in _pirepDisplayPoints) LatLng(p.lat, p.lon),
      ];
      if (points.isEmpty) return;
      if (points.length == 1) {
        _mapController.move(points.first, 5);
        return;
      }
      final bounds = LatLngBounds.fromPoints(points);
      _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(32)));
    });
  }

  Color _hazardColor(String hazard) {
    switch (hazard.toUpperCase()) {
      case 'TS':
      case 'CONVECTIVE':
        return Colors.red;
      case 'VA':
        return Colors.brown;
      case 'TURB':
        return Colors.orange;
      case 'ICE':
        return Colors.cyan.shade700;
      case 'TC':
        return Colors.purple;
      default:
        return Colors.deepOrange;
    }
  }

  String get _title {
    if (widget.routeLabel != null && widget.routeLabel!.isNotEmpty) {
      return widget.routeLabel!;
    }
    return widget.waypoints.map((w) => w.icao).join(' → ');
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final routeLine = widget.waypoints.map((w) => LatLng(w.lat, w.lon)).toList();
    final mapHeight = MediaQuery.of(context).size.height * 0.42;
    final selected = _selectedMatchIndex;
    final selectedPirep = _selectedPirepIndex;

    return Scaffold(
      appBar: AppBar(
        title: Text(_title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (widget.savedRoutesStore != null)
            IconButton(
              onPressed: _toggleSaveRoute,
              tooltip: _routeSaved ? l.unsaveRoute : l.saveRoute,
              icon: Icon(
                _routeSaved ? Icons.bookmark : Icons.bookmark_border,
                color: _routeSaved ? Theme.of(context).colorScheme.primary : null,
              ),
            ),
          IconButton(
            onPressed: _loading ? null : _query,
            icon: const Icon(Icons.refresh),
            tooltip: l.refresh,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: mapHeight.clamp(220.0, 420.0),
            child: RepaintBoundary(
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: routeLine.isNotEmpty ? routeLine.first : const LatLng(25.0, 121.0),
                        initialZoom: routeLine.length <= 1 ? 5 : 4,
                        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                        onTap: _onMapTap,
                      ),
                      children: [
                        const SigmetBasemapLayer(),
                        if (_matches.isNotEmpty)
                          PolygonLayer(
                            polygons: [
                              for (var i = 0; i < _matches.length; i++)
                                _buildPolygon(_matches[i], i, selected == i),
                            ],
                          ),
                        if (routeLine.length >= 2)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: routeLine,
                                color: _loading ? Colors.blue.shade300 : Colors.blue.shade700,
                                strokeWidth: _loading ? 2.5 : 3,
                                pattern: _loading
                                    ? StrokePattern.dashed(segments: [8, 8])
                                    : const StrokePattern.solid(),
                              ),
                            ],
                          ),
                        if (_loading && routeLine.length >= 2)
                          RouteQueryPlaneMarker(
                            waypoints: widget.waypoints,
                            progress: _queryProgress,
                          ),
                        if (_matches.isNotEmpty)
                          MarkerLayer(
                            markers: [
                              for (var i = 0; i < _matches.length; i++)
                                _buildNumberMarker(i, selected == i),
                            ],
                          ),
                        if (_pirepMatches.isNotEmpty)
                          MarkerLayer(
                            markers: [
                              for (var i = 0; i < _pirepMatches.length; i++)
                                _buildPirepMarker(i, selectedPirep == i),
                            ],
                          ),
                        MarkerLayer(
                          markers: [
                            for (var i = 0; i < widget.waypoints.length; i++)
                              Marker(
                                point: LatLng(widget.waypoints[i].lat, widget.waypoints[i].lon),
                                width: 36,
                                height: 36,
                                child: Icon(Icons.flight, color: Colors.blue.shade900, size: 28),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (selectedPirep != null && selectedPirep < _pirepMatches.length)
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 8,
                        child: Builder(
                          builder: (context) {
                            final siblings = _pirepSiblings[selectedPirep] ?? [selectedPirep];
                            final pos = siblings.indexOf(selectedPirep);
                            return _PirepPopup(
                              l: l,
                              match: _pirepMatches[selectedPirep],
                              onClose: _clearPirepSelection,
                              pageLabel: siblings.length > 1 ? '${pos + 1} / ${siblings.length}' : null,
                              onPrev: siblings.length > 1
                                  ? () => _selectPirep(siblings[(pos - 1 + siblings.length) % siblings.length])
                                  : null,
                              onNext: siblings.length > 1
                                  ? () => _selectPirep(siblings[(pos + 1) % siblings.length])
                                  : null,
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Material(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.routeWxDecode, style: Theme.of(context).textTheme.titleSmall),
                  if (_loading) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _queryProgress > 0 ? _queryProgress : null,
                          minHeight: 6,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _queryStatus,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          Text(
                            '${(_queryProgress * 100).round()}%',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      l.queryProgressHint,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ] else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    )
                  else if (_info != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(_info!, style: Theme.of(context).textTheme.bodySmall),
                    ),
                  if (_queriedAt != null)
                    Text(
                      'UTC ${_queriedAt!.toIso8601String().substring(0, 16).replaceFirst('T', ' ')} · ${l.awcSourceLine}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading && _matches.isEmpty
                ? _QueryLoadingPanel(
                    l: l,
                    waypoints: widget.waypoints,
                    progress: _queryProgress,
                    status: _queryStatus,
                  )
                : _matches.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _error == null ? l.noSigmetMatch : '',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _listScrollController,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: _matches.length,
                        itemBuilder: (context, i) {
                          final m = _matches[i];
                          return _SigmetCard(
                            key: _cardKeys[i],
                            l: l,
                            index: i + 1,
                            match: m,
                            color: _hazardColor(m.sigmet.hazard),
                            selected: selected == i,
                            onTap: () => _selectMatch(i),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Marker _buildPirepMarker(int index, bool isSelected) {
    final m = _pirepMatches[index];
    final r = m.report;
    final p = _pirepDisplayPoints.length > index ? _pirepDisplayPoints[index] : r.point;
    final hazardous = r.isHazardous;
    final bg = hazardous ? Colors.red.shade700 : Colors.blueGrey.shade600;
    final siblings = _pirepSiblings[index];
    final groupSize = siblings?.length ?? 1;
    return Marker(
      point: LatLng(p.lat, p.lon),
      width: groupSize > 1 ? 48 : 44,
      height: groupSize > 1 ? 48 : 44,
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () => _selectPirep(index),
        behavior: HitTestBehavior.opaque,
        child: Material(
          color: Colors.transparent,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: isSelected ? 36 : 32,
                height: isSelected ? 36 : 32,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.amber.shade700 : bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1)),
                  ],
                ),
                child: Center(
                  child: hazardous
                      ? const Text(
                          '!',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        )
                      : Icon(
                          r.isAirep ? Icons.sensors : Icons.record_voice_over,
                          color: Colors.white,
                          size: 18,
                        ),
                ),
              ),
              if (groupSize > 1)
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 1),
                    ),
                    child: Text(
                      '$groupSize',
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Marker _buildNumberMarker(int index, bool isSelected) {
    final c = RouteSigmetMatcher.polygonCentroid(_matches[index].sigmet.coords);
    final hazard = _hazardColor(_matches[index].sigmet.hazard);
    return Marker(
      point: LatLng(c.lat, c.lon),
      width: 52,
      height: 52,
      alignment: Alignment.center,
      child: GestureDetector(
        onTap: () => _selectMatch(index),
        behavior: HitTestBehavior.opaque,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: CircleAvatar(
              radius: isSelected ? 16 : 14,
              backgroundColor: isSelected ? Colors.amber.shade700 : hazard,
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Polygon<Object> _buildPolygon(RouteSigmetMatch match, int index, bool isSelected) {
    final hazardColor = _hazardColor(match.sigmet.hazard);
    return Polygon(
      points: match.sigmet.coords.map((c) => LatLng(c.lat, c.lon)).toList(),
      color: hazardColor.withValues(alpha: isSelected ? 0.45 : 0.28),
      borderColor: isSelected ? Colors.amber.shade800 : hazardColor,
      borderStrokeWidth: isSelected ? 3.5 : 2,
    );
  }
}

class _QueryLoadingPanel extends StatelessWidget {
  const _QueryLoadingPanel({
    required this.l,
    required this.waypoints,
    required this.progress,
    required this.status,
  });

  final AppStrings l;
  final List<RouteWaypoint> waypoints;
  final double progress;
  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final routeLabel = waypoints.map((w) => w.icao).join(' → ');
    final steps = [
      _StepState(l.stepSigmet, progress >= 0.62),
      _StepState(l.stepPirep, progress >= 0.95),
      _StepState(l.stepMatch, progress >= 1.0),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(l.queryingRouteWx, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(routeLabel, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        for (final step in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Icon(
                  step.done ? Icons.check_circle : Icons.radio_button_unchecked,
                  size: 20,
                  color: step.done ? Colors.green.shade700 : theme.colorScheme.outline,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(step.label, style: theme.textTheme.bodyMedium)),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 6),
                Text(
                  l.queryProgressDetail((progress * 100).round()),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepState {
  const _StepState(this.label, this.done);
  final String label;
  final bool done;
}

class _PirepPopup extends StatelessWidget {
  const _PirepPopup({
    required this.l,
    required this.match,
    required this.onClose,
    this.pageLabel,
    this.onPrev,
    this.onNext,
  });

  final AppStrings l;
  final RoutePirepMatch match;
  final VoidCallback onClose;
  final String? pageLabel;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = match.report;
    final hazardous = r.isHazardous;
    final accent = hazardous ? Colors.red.shade700 : Colors.blueGrey.shade700;

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(12),
      color: theme.colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 0),
              child: Row(
                children: [
                  if (onPrev != null)
                    IconButton(
                      onPressed: onPrev,
                      icon: const Icon(Icons.chevron_left, size: 22),
                      tooltip: l.prevReport,
                      visualDensity: VisualDensity.compact,
                    ),
                  Icon(
                    hazardous ? Icons.error_outline : Icons.info_outline,
                    color: accent,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      PirepDecoder.summaryTitle(l, match),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (pageLabel != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(pageLabel!, style: theme.textTheme.labelSmall),
                    ),
                  if (onNext != null)
                    IconButton(
                      onPressed: onNext,
                      icon: const Icon(Icons.chevron_right, size: 22),
                      tooltip: l.nextReport,
                      visualDensity: VisualDensity.compact,
                    ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: l.close,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: Text(
                PirepDecoder.typeLabel(l, r),
                style: theme.textTheme.labelSmall,
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...PirepDecoder.detailLines(l, match).map(
                      (line) => Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(line, style: theme.textTheme.bodySmall),
                      ),
                    ),
                    if (r.rawOb.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(l.rawReport, style: theme.textTheme.labelMedium),
                      SelectableText(r.rawOb, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SigmetCard extends StatelessWidget {
  const _SigmetCard({
    super.key,
    required this.l,
    required this.index,
    required this.match,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final AppStrings l;
  final int index;
  final RouteSigmetMatch match;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = match.sigmet;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: selected ? 2 : 0,
      color: selected ? _selectedFill : theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? Colors.amber.shade700 : theme.dividerColor.withValues(alpha: 0.35),
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: selected ? Colors.amber.shade700 : color,
                    child: Text(
                      '$index',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(Icons.warning_amber_rounded, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      SigmetDecoder.hazardLabel(l, s.hazard, qualifier: s.qualifier),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(match.kindSummary(l), style: theme.textTheme.bodySmall),
              const Divider(height: 20),
              ...SigmetDecoder.detailLines(s, l).map((line) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(line, style: theme.textTheme.bodyMedium),
                  )),
              if (s.rawText.isNotEmpty) ...[
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(l.rawReport),
                  children: [SelectableText(s.rawText, style: theme.textTheme.bodySmall)],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
