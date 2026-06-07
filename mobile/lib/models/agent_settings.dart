class AgentSettings {
  const AgentSettings({
    this.apiKey = '',
    this.baseUrl = 'https://api.deepseek.com',
    this.model = 'deepseek-chat',
  });

  final String apiKey;
  final String baseUrl;
  final String model;

  bool get hasApiKey => apiKey.trim().isNotEmpty;

  factory AgentSettings.fromEnvironment() {
    return AgentSettings(
      apiKey: const String.fromEnvironment('AGENT_API_KEY', defaultValue: ''),
      baseUrl: _nonEmpty(
        const String.fromEnvironment('AGENT_BASE_URL', defaultValue: ''),
        'https://api.deepseek.com',
      ),
      model: _nonEmpty(
        const String.fromEnvironment('AGENT_MODEL', defaultValue: ''),
        'deepseek-chat',
      ),
    );
  }

  static String _nonEmpty(String value, String fallback) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  AgentSettings copyWith({
    String? apiKey,
    String? baseUrl,
    String? model,
  }) {
    return AgentSettings(
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
    );
  }
}
