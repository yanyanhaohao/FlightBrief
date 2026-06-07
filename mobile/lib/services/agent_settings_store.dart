import '../models/agent_settings.dart';
import 'app_local_store.dart';

class AgentSettingsStore {
  AgentSettingsStore._();
  static final AgentSettingsStore instance = AgentSettingsStore._();

  AgentSettings _cached = const AgentSettings();
  AgentSettings get current => _cached;

  Future<AgentSettings> load() async {
    final env = AgentSettings.fromEnvironment();
    final stored = await AppLocalStore.instance.loadAgentSettings();

    // Shipped APK: compile-time key (--dart-define-from-file) is used automatically.
    // Installers do not need to open settings.
    if (env.hasApiKey) {
      _cached = env;
      if (!stored.hasApiKey ||
          stored.apiKey != env.apiKey ||
          stored.baseUrl != env.baseUrl ||
          stored.model != env.model) {
        await AppLocalStore.instance.saveAgentSettings(env);
      }
      return _cached;
    }

    _cached = stored;
    return _cached;
  }

  Future<void> save(AgentSettings settings) async {
    _cached = settings;
    await AppLocalStore.instance.saveAgentSettings(settings);
  }
}
