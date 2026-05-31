import '../models/custom_route_template.dart';
import '../models/custom_waypoint.dart';
import 'app_local_store.dart';

class CustomWaypointStore {
  List<CustomWaypoint>? _cache;

  Future<List<CustomWaypoint>> list() async {
    _cache ??= await AppLocalStore.instance.loadCustomWaypoints();
    return List.from(_cache!);
  }

  Future<void> reload() async {
    _cache = await AppLocalStore.instance.loadCustomWaypoints();
  }

  CustomWaypoint? byId(String id) {
    final norm = CustomWaypoint.normalizeId(id);
    final items = _cache;
    if (items == null) return null;
    for (final w in items) {
      if (w.id == norm) return w;
    }
    return null;
  }

  Future<CustomWaypoint?> findById(String id) async {
    await list();
    return byId(id);
  }

  /// Merge by ID; same ID overwrites.
  Future<int> importMerge(List<CustomWaypoint> incoming) async {
    final map = {for (final w in await list()) w.id: w};
    for (final w in incoming) {
      map[w.id] = w;
    }
    _cache = map.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    await AppLocalStore.instance.saveCustomWaypoints(_cache!);
    return incoming.length;
  }

  Future<void> clearAll() async {
    _cache = [];
    await AppLocalStore.instance.saveCustomWaypoints([]);
  }
}

class CustomRouteTemplateStore {
  List<CustomRouteTemplate>? _cache;

  Future<List<CustomRouteTemplate>> list() async {
    _cache ??= await AppLocalStore.instance.loadCustomRouteTemplates();
    return List.from(_cache!);
  }

  Future<void> reload() async {
    _cache = await AppLocalStore.instance.loadCustomRouteTemplates();
  }

  /// Merge by route ID; same ID overwrites.
  Future<int> importMerge(List<CustomRouteTemplate> incoming) async {
    final map = {for (final r in await list()) r.id: r};
    for (final r in incoming) {
      map[r.id] = r;
    }
    _cache = map.values.toList()..sort((a, b) => a.id.compareTo(b.id));
    await AppLocalStore.instance.saveCustomRouteTemplates(_cache!);
    return incoming.length;
  }

  Future<void> clearAll() async {
    _cache = [];
    await AppLocalStore.instance.saveCustomRouteTemplates([]);
  }
}

/// Shared singletons for route-only custom data.
class RouteCustomData {
  RouteCustomData._();
  static final waypoints = CustomWaypointStore();
  static final routes = CustomRouteTemplateStore();
}
