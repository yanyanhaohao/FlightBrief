import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/agent_message.dart';
import '../services/agent_recent_questions_store.dart';
import '../services/agent_settings_store.dart';
import '../services/weather_agent.dart';
import '../widgets/agent_result_cards.dart';
import 'agent_settings_screen.dart';

class AgentChatScreen extends StatefulWidget {
  const AgentChatScreen({super.key});

  @override
  State<AgentChatScreen> createState() => _AgentChatScreenState();
}

class _AgentChatScreenState extends State<AgentChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _agent = WeatherAgent();

  final List<AgentMessage> _messages = [];
  List<String> _recentQuestions = [];
  bool _busy = false;
  bool _hasApiKey = false;

  static const _suggestionsZh = [
    '北京现在天气怎么样？',
    '成都明天会下雨吗？',
    '上海空气质量怎么样？',
  ];
  static const _suggestionsEn = [
    'How is the weather in Beijing now?',
    'Will it rain in Chengdu tomorrow?',
    'What is the air quality in Shanghai?',
  ];

  @override
  void initState() {
    super.initState();
    _refreshSettings();
    _loadRecentQuestions();
  }

  Future<void> _loadRecentQuestions() async {
    final list = await AgentRecentQuestionsStore.instance.load();
    if (mounted) setState(() => _recentQuestions = list);
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refreshSettings() async {
    final settings = await AgentSettingsStore.instance.load();
    if (mounted) setState(() => _hasApiKey = settings.hasApiKey);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AgentSettingsScreen()),
    );
    await _refreshSettings();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _busy) return;

    final l = L10n.of(context);
    setState(() {
      _busy = true;
      if (preset == null) _input.clear();
    });

    final recent = await AgentRecentQuestionsStore.instance.add(text);
    if (mounted) setState(() => _recentQuestions = recent);

    try {
      final result = await _agent.run(
        userText: text,
        english: l.isEn,
        history: _messages,
      );
      if (!mounted) return;
      setState(() => _messages.addAll(result.messages));
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          AgentMessage(id: 'err_${DateTime.now().microsecondsSinceEpoch}', kind: AgentMessageKind.error, text: e.toString()),
        );
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  List<AgentMessage> get _visibleMessages => _messages
      .where(
        (m) =>
            m.kind == AgentMessageKind.user ||
            m.kind == AgentMessageKind.output ||
            m.kind == AgentMessageKind.error,
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final theme = Theme.of(context);
    final suggestions = l.isEn ? _suggestionsEn : _suggestionsZh;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.agentTitle),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: l.agentSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_hasApiKey)
            MaterialBanner(
              content: Text(l.agentNoKeyBanner),
              actions: [
                TextButton(onPressed: _openSettings, child: Text(l.agentConfigure)),
              ],
            ),
          Expanded(
            child: _messages.isEmpty
                ? _EmptyState(
                    title: l.agentEmptyTitle,
                    suggestions: suggestions,
                    onTapSuggestion: _send,
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    itemCount: _visibleMessages.length,
                    itemBuilder: (context, index) => _MessageBubble(message: _visibleMessages[index]),
                  ),
          ),
          if (_busy)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 8),
                    Text(l.agentWorking, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: Column(
                children: [
                  Text(
                    l.agentEmptySubtitle,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.agentAirQualitySourceNote,
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.outline),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_recentQuestions.isNotEmpty) ...[
                    Text(
                      l.agentRecentQuestions,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _recentQuestions
                          .map(
                            (q) => ActionChip(
                              label: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.sizeOf(context).width * 0.72,
                                ),
                                child: Text(
                                  q,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              onPressed: _busy ? null : () => _send(q),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          enabled: !_busy,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: l.agentInputHint,
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _busy ? null : () => _send(),
                        child: Icon(Icons.send, size: 20, color: theme.colorScheme.onPrimary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.suggestions,
    required this.onTapSuggestion,
  });

  final String title;
  final List<String> suggestions;
  final ValueChanged<String> onTapSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Icon(Icons.smart_toy_outlined, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 12),
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: suggestions
              .map(
                (s) => ActionChip(
                  label: Text(s),
                  onPressed: () => onTapSuggestion(s),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final AgentMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    switch (message.kind) {
      case AgentMessageKind.user:
        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(left: 48, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(message.text),
          ),
        );
      case AgentMessageKind.output:
        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.only(right: 24, bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: message.hasStructuredCards
                ? AgentResultCards(
                    currentWeather: message.currentWeather,
                    dailyForecast: message.dailyForecast,
                    hourlyForecast: message.hourlyForecast,
                    airQuality: message.airQuality,
                    airQualityForecast: message.airQualityForecast,
                    summary: message.text.trim().isEmpty ? null : message.text,
                    english: L10n.of(context).isEn,
                  )
                : Text(
                    message.text.trim().isEmpty ? L10n.of(context).agentNoAnswer : message.text,
                  ),
          ),
        );
      case AgentMessageKind.error:
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(message.text, style: TextStyle(color: theme.colorScheme.error)),
        );
      case AgentMessageKind.thinking:
      case AgentMessageKind.action:
        return const SizedBox.shrink();
    }
  }
}
