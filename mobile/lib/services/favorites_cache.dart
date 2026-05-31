import '../models/favorite.dart';
import 'app_local_store.dart';

/// Persist favorites locally for weather checks (no background worker).
Future<void> syncFavoritesCache(List<FavoriteAirport> favorites) async {
  await AppLocalStore.instance.saveFavoritesCache(favorites);
}
