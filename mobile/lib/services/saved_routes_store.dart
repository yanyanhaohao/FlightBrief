import '../models/saved_route.dart';
import '../models/sigmet_models.dart';
import 'app_local_store.dart';

/// Saved flight routes (local device storage, same pattern as guest favorites).
class SavedRoutesStore {
  Future<List<SavedRoute>> list() => AppLocalStore.instance.loadSavedRoutes();

  Future<void> add({
    required List<RouteWaypoint> waypoints,
    required double corridorNm,
    String? name,
  }) async {
    if (waypoints.length < 2) return;
    final items = await list();
    final summary = waypoints.map((w) => w.icao).join(' → ');
    final duplicate = items.indexWhere((r) => r.summary == summary);
    final route = SavedRoute(
      id: duplicate >= 0 ? items[duplicate].id : DateTime.now().millisecondsSinceEpoch.toString(),
      name: name?.trim().isNotEmpty == true ? name!.trim() : summary,
      waypoints: List.from(waypoints),
      corridorNm: corridorNm,
    );
    if (duplicate >= 0) {
      items[duplicate] = route;
    } else {
      items.add(route);
    }
    await AppLocalStore.instance.saveSavedRoutes(items);
  }

  Future<void> remove(String id) async {
    final items = await list();
    items.removeWhere((r) => r.id == id);
    await AppLocalStore.instance.saveSavedRoutes(items);
  }

  bool matchesSaved(List<SavedRoute> items, List<RouteWaypoint> waypoints) {
    if (waypoints.length < 2) return false;
    final summary = waypoints.map((w) => w.icao).join(' → ');
    return items.any((r) => r.summary == summary);
  }
}
