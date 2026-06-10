import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/agent_recent_questions_store.dart';

/// Agent chat input with a recent-questions dropdown shown on focus.
class AgentQueryInputField extends StatefulWidget {
  const AgentQueryInputField({
    super.key,
    required this.controller,
    required this.recentQuestions,
    required this.onSubmitted,
    this.enabled = true,
    this.hintText,
  });

  final TextEditingController controller;
  final List<String> recentQuestions;
  final VoidCallback onSubmitted;
  final bool enabled;
  final String? hintText;

  @override
  State<AgentQueryInputField> createState() => _AgentQueryInputFieldState();
}

class _AgentQueryInputFieldState extends State<AgentQueryInputField> {
  final _focusNode = FocusNode();
  bool _hideDropdown = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) _hideDropdown = false;
    setState(() {});
  }

  void _onTextChanged() {
    if (_focusNode.hasFocus) _hideDropdown = false;
    setState(() {});
  }

  List<String> get _visibleRecent {
    if (!_focusNode.hasFocus || _hideDropdown || widget.recentQuestions.isEmpty) {
      return const [];
    }
    final query = widget.controller.text.trim().toLowerCase();
    final items = widget.recentQuestions.take(AgentRecentQuestionsStore.maxCount).toList();
    if (query.isEmpty) return items;
    return items.where((q) => q.toLowerCase().contains(query)).toList();
  }

  void _pickRecent(String question) {
    widget.controller.text = question;
    widget.controller.selection = TextSelection.collapsed(offset: question.length);
    _hideDropdown = true;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final theme = Theme.of(context);
    final recent = _visibleRecent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recent.isNotEmpty) ...[
          Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            color: theme.colorScheme.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Text(
                    l.agentRecentQuestions,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                ...recent.map(
                  (q) => InkWell(
                    onTap: widget.enabled ? () => _pickRecent(q) : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      child: Text(
                        q,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
        ],
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          enabled: widget.enabled,
          minLines: 1,
          maxLines: 4,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => widget.onSubmitted(),
          decoration: InputDecoration(
            hintText: widget.hintText,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
      ],
    );
  }
}
