import '../models/favorite.dart';
import 'app_local_store.dart';
import 'auth_api.dart';

/// Guest: favorites on device only. Logged-in: sync via auth API with local fallback.
class FavoritesStore {
  FavoritesStore({AuthApi? auth}) : _auth = auth;

  final AuthApi? _auth;

  bool get isGuest => _auth == null;

  Future<List<FavoriteAirport>> list() async {
    if (_auth != null) {
      try {
        final items = await _auth!.listFavorites();
        await AppLocalStore.instance.saveFavoritesCache(items);
        return items;
      } catch (_) {
        return AppLocalStore.instance.loadFavoritesCache();
      }
    }
    return AppLocalStore.instance.loadFavoritesCache();
  }

  Future<void> add(String icao, {String label = ''}) async {
    final code = icao.toUpperCase();
    if (_auth != null) {
      await _auth!.addFavorite(code, label: label);
      return;
    }
    final items = await AppLocalStore.instance.loadFavoritesCache();
    if (items.any((f) => f.icao == code)) {
      if (label.isNotEmpty) {
        final next = items
            .map((f) => f.icao == code ? FavoriteAirport(icao: code, label: label) : f)
            .toList();
        await AppLocalStore.instance.saveFavoritesCache(next);
      }
      return;
    }
    items.add(FavoriteAirport(icao: code, label: label));
    await AppLocalStore.instance.saveFavoritesCache(items);
  }

  Future<void> remove(String icao) async {
    final code = icao.toUpperCase();
    if (_auth != null) {
      await _auth!.removeFavorite(code);
      return;
    }
    final items = await AppLocalStore.instance.loadFavoritesCache();
    items.removeWhere((f) => f.icao == code);
    await AppLocalStore.instance.saveFavoritesCache(items);
  }
}
