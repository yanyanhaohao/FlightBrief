import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/agent_settings.dart';
import '../models/custom_route_template.dart';
import '../models/custom_waypoint.dart';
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
  static const _customWaypointsFile = 'custom_waypoints.json';
  static const _customRouteTemplatesFile = 'custom_route_templates.json';
  static const _agentRecentQuestionsFile = 'agent_recent_questions.json';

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

  Future<AgentSettings> loadAgentSettings() async {
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      final j = Map<String, dynamic>.from(jsonDecode(text) as Map);
      return AgentSettings(
        apiKey: j['agentApiKey']?.toString() ?? '',
        baseUrl: j['agentBaseUrl']?.toString().trim().isNotEmpty == true
            ? j['agentBaseUrl'].toString()
            : 'https://api.deepseek.com',
        model: j['agentModel']?.toString().trim().isNotEmpty == true
            ? j['agentModel'].toString()
            : 'deepseek-chat',
      );
    } catch (_) {
      return const AgentSettings();
    }
  }

  Future<void> saveAgentSettings(AgentSettings settings) async {
    Map<String, dynamic> j = {};
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      j = Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {}
    j['agentApiKey'] = settings.apiKey;
    j['agentBaseUrl'] = settings.baseUrl;
    j['agentModel'] = settings.model;
    await (await _file(_settingsFile)).writeAsString(jsonEncode(j));
  }

  Future<bool> loadAgentIntroPromptDismissed() async {
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      final j = Map<String, dynamic>.from(jsonDecode(text) as Map);
      return j['agentIntroPromptDismissed'] as bool? ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> setAgentIntroPromptDismissed(bool dismissed) async {
    Map<String, dynamic> j = {};
    try {
      final text = await (await _file(_settingsFile)).readAsString();
      j = Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {}
    j['agentIntroPromptDismissed'] = dismissed;
    await (await _file(_settingsFile)).writeAsString(jsonEncode(j));
  }

  Future<List<CustomWaypoint>> loadCustomWaypoints() async {
    try {
      final text = await (await _file(_customWaypointsFile)).readAsString();
      final j = jsonDecode(text) as Map<String, dynamic>;
      final list = j['waypoints'] as List<dynamic>? ?? [];
      return list.map((e) => CustomWaypoint.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomWaypoints(List<CustomWaypoint> items) async {
    final payload = {
      'version': 1,
      'waypoints': items.map((w) => w.toJson()).toList(),
    };
    await (await _file(_customWaypointsFile)).writeAsString(jsonEncode(payload));
  }

  Future<List<CustomRouteTemplate>> loadCustomRouteTemplates() async {
    try {
      final text = await (await _file(_customRouteTemplatesFile)).readAsString();
      final j = jsonDecode(text) as Map<String, dynamic>;
      final list = j['routes'] as List<dynamic>? ?? [];
      return list.map((e) => CustomRouteTemplate.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveCustomRouteTemplates(List<CustomRouteTemplate> items) async {
    final payload = {
      'version': 1,
      'routes': items.map((r) => r.toJson()).toList(),
    };
    await (await _file(_customRouteTemplatesFile)).writeAsString(jsonEncode(payload));
  }

  Future<List<String>> loadAgentRecentQuestions() async {
    try {
      final text = await (await _file(_agentRecentQuestionsFile)).readAsString();
      final list = jsonDecode(text) as List<dynamic>;
      return list.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAgentRecentQuestions(List<String> questions) async {
    await (await _file(_agentRecentQuestionsFile)).writeAsString(jsonEncode(questions));
  }
}
