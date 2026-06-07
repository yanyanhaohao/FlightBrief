import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/agent_settings.dart';
import '../services/agent_settings_store.dart';

class AgentSettingsScreen extends StatefulWidget {
  const AgentSettingsScreen({super.key});

  @override
  State<AgentSettingsScreen> createState() => _AgentSettingsScreenState();
}

class _AgentSettingsScreenState extends State<AgentSettingsScreen> {
  final _baseUrl = TextEditingController();
  final _model = TextEditingController();
  String _storedApiKey = '';
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _baseUrl.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final settings = await AgentSettingsStore.instance.load();
    _storedApiKey = settings.apiKey;
    _baseUrl.text = settings.baseUrl;
    _model.text = settings.model;
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _editApiKey() async {
    final l = L10n.of(context);
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l.agentApiKeyLabel),
          content: TextField(
            controller: controller,
            obscureText: true,
            enableSuggestions: false,
            autocorrect: false,
            keyboardType: TextInputType.visiblePassword,
            decoration: InputDecoration(
              hintText: l.agentApiKeyEditHint,
              border: const OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: Text(l.confirm)),
          ],
        );
      },
    );
    controller.dispose();
    if (result == null) return;
    if (result.isNotEmpty) {
      setState(() => _storedApiKey = result);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AgentSettingsStore.instance.save(
        AgentSettings(
          apiKey: _storedApiKey,
          baseUrl: _baseUrl.text.trim(),
          model: _model.text.trim(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).agentSettingsSaved)),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.agentSettings)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l.agentSettingsHelp, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.agentApiKeyLabel),
                  subtitle: Text(_storedApiKey.isEmpty ? l.agentApiKeyNotSet : l.agentApiKeyConfigured),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: _editApiKey,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _baseUrl,
                  decoration: InputDecoration(
                    labelText: l.agentBaseUrlLabel,
                    hintText: 'https://api.deepseek.com',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _model,
                  decoration: InputDecoration(
                    labelText: l.agentModelLabel,
                    hintText: 'deepseek-chat',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_outlined),
                  label: Text(l.agentSaveSettings),
                ),
              ],
            ),
    );
  }
}
