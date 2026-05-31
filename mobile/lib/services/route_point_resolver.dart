import '../l10n/app_strings.dart';
import '../models/custom_waypoint.dart';
import '../models/sigmet_models.dart';
import '../services/airport_geo.dart';
import '../services/airport_resolver.dart';
import 'custom_route_store.dart';

enum RoutePointKind { customWaypoint, airport }

class RoutePointOption {
  const RoutePointOption.custom(this.waypoint)
      : kind = RoutePointKind.customWaypoint,
        airport = null;

  const RoutePointOption.airport(this.airport)
      : kind = RoutePointKind.airport,
        waypoint = null;

  final RoutePointKind kind;
  final CustomWaypoint? waypoint;
  final AirportEntry? airport;

  String code(AppStrings l) {
    if (kind == RoutePointKind.customWaypoint) return waypoint!.id;
    return airport!.icao;
  }

  String title(AppStrings l) {
    if (kind == RoutePointKind.customWaypoint) return waypoint!.displayLabel;
    return AirportResolver.displayLabel(airport!, preferEnglish: l.isEn);
  }

  String subtitle(AppStrings l) {
    if (kind == RoutePointKind.customWaypoint) {
      final w = waypoint!;
      return '${w.lat.toStringAsFixed(2)}°, ${w.lon.toStringAsFixed(2)}°';
    }
    return AirportResolver.displaySubtitle(airport!);
  }
}

/// Resolves route waypoints: custom @ points + standard airports. Route section only.
class RoutePointResolver {
  RoutePointResolver({AirportGeoService? geo}) : _geo = geo ?? AirportGeoService();

  final AirportGeoService _geo;

  Future<void> ensureLoaded() async {
    await RouteCustomData.waypoints.list();
  }

  Future<List<RoutePointOption>> suggest(String raw, AppStrings l, {int limit = 10}) async {
    await ensureLoaded();
    final text = raw.trim();
    if (text.isEmpty) return [];

    final upper = text.toUpperCase();
    final options = <RoutePointOption>[];
    final seen = <String>{};

    if (upper.startsWith('@') || text.startsWith('@')) {
      final q = CustomWaypoint.normalizeId(text);
      for (final w in await RouteCustomData.waypoints.list()) {
        if (w.id.startsWith(q) || q.length <= 1) {
          if (seen.add(w.id)) options.add(RoutePointOption.custom(w));
        }
        if (options.length >= limit) break;
      }
      return options;
    }

    for (final w in await RouteCustomData.waypoints.list()) {
      if (w.id.contains(upper) && seen.add(w.id)) {
        options.add(RoutePointOption.custom(w));
      }
      if (options.length >= limit) return options;
    }

    final airports = await AirportResolver.suggest(text, limit: limit);
    for (final a in airports) {
      if (seen.add(a.icao)) options.add(RoutePointOption.airport(a));
      if (options.length >= limit) break;
    }
    return options;
  }

  Future<RouteWaypoint?> resolveOption(RoutePointOption option, AppStrings l, {String? query}) async {
    if (option.kind == RoutePointKind.customWaypoint) {
      final w = option.waypoint!;
      return RouteWaypoint(icao: w.id, label: w.displayLabel, lat: w.lat, lon: w.lon);
    }
    final entry = option.airport!;
    return airportEntryToWaypoint(entry, _geo, preferEnglish: l.isEn);
  }

  Future<RouteWaypoint?> resolveRef(String ref, AppStrings l) async {
    await ensureLoaded();
    final t = ref.trim();
    if (t.isEmpty) return null;

    if (CustomWaypoint.isCustomId(t) || t.startsWith('@')) {
      final w = await RouteCustomData.waypoints.findById(t);
      if (w == null) return null;
      return RouteWaypoint(icao: w.id, label: w.displayLabel, lat: w.lat, lon: w.lon);
    }

    final outcome = await AirportResolver.search(t, l);
    if (!outcome.isResolved) return null;
    if (outcome.entry != null) {
      return airportEntryToWaypoint(outcome.entry!, _geo, preferEnglish: l.isEn);
    }
    final geo = await _geo.lookup(outcome.icao!);
    if (geo == null) return null;
    return RouteWaypoint(
      icao: outcome.icao!,
      label: outcome.icao!,
      lat: geo.lat,
      lon: geo.lon,
    );
  }

  Future<({List<RouteWaypoint> waypoints, List<String> errors})> resolveRouteTemplate(
    List<String> pointRefs,
    AppStrings l,
  ) async {
    final waypoints = <RouteWaypoint>[];
    final errors = <String>[];
    for (final ref in pointRefs) {
      final wp = await resolveRef(ref, l);
      if (wp == null) {
        errors.add(ref);
      } else {
        waypoints.add(wp);
      }
    }
    return (waypoints: waypoints, errors: errors);
  }
}
