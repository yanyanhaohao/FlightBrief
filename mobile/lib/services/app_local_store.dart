import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/favorite.dart';
import '../models/saved_route.dart';

/// Lightweight JSON files in app documents (no shared_preferences).
class AppLocalStore {
  AppLocalStore._();
  static final AppLocalStore instance = AppLocalStore._();

  static const _favoritesFile = 'favorites_cache.json';
  static const _savedRoutesFile = 'saved_routes.json';
  static const _watchStateFile = 'weather_watch_state.json';
  static const _settingsFile = 'app_settings.json';

  Future<File> _file(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$name');
  }

  Future<List<FavoriteAirport>> loadFavoritesCache() async {
    try {
      final text = await (await _file(_favoritesFile)).readAsString();
      final list = jsonDecode(text) as List<dynamic>;
      return list.map((e) => FavoriteAirport.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveFavoritesCache(List<FavoriteAirport> items) async {
    final payload = items.map((f) => {'icao': f.icao, 'label': f.label}).toList();
    await (await _file(_favoritesFile)).writeAsString(jsonEncode(payload));
  }

  Future<List<SavedRoute>> loadSavedRoutes() async {
    try {
      final text = await (await _file(_savedRoutesFile)).readAsString();
      final list = jsonDecode(text) as List<dynamic>;
      return list.map((e) => SavedRoute.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSavedRoutes(List<SavedRoute> items) async {
    final payload = items.map((r) => r.toJson()).toList();
    await (await _file(_savedRoutesFile)).writeAsString(jsonEncode(payload));
  }

  Future<Map<String, dynamic>> loadWatchState() async {
    try {
      final text = await (await _file(_watchStateFile)).readAsString();
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> saveWatchState(Map<String, dynamic> state) async {
    await (await _file(_watchStateFile)).writeAsString(jsonEncode(state));
  }

  Future<bool> weatherAlertsEnabled() async {
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      final j = jsonDecode(text) as Map<String, dynamic>;
      return j['weatherAlerts'] as bool? ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> setWeatherAlertsEnabled(bool enabled) async {
    Map<String, dynamic> j = {};
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      j = Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {}
    j['weatherAlerts'] = enabled;
    await (await _file(_settingsFile)).writeAsString(jsonEncode(j));
  }

  Future<String> loadLanguageCode() async {
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      final j = Map<String, dynamic>.from(jsonDecode(text) as Map);
      final code = j['languageCode']?.toString();
      if (code == 'en' || code == 'zh') return code!;
    } catch (_) {}
    return 'zh';
  }

  Future<void> saveLanguageCode(String code) async {
    Map<String, dynamic> j = {};
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      j = Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {}
    j['languageCode'] = code;
    await (await _file(_settingsFile)).writeAsString(jsonEncode(j));
  }
}
