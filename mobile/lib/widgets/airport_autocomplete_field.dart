import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/airport_resolver.dart';

/// Airport search with live local suggestions below the field.
class AirportAutocompleteField extends StatefulWidget {
  const AirportAutocompleteField({
    super.key,
    required this.controller,
    required this.onSelected,
    this.enabled = true,
    this.busy = false,
    this.decoration,
    this.onSubmitted,
    this.trailing,
    this.maxSuggestions = 10,
  });

  final TextEditingController controller;
  final ValueChanged<AirportEntry> onSelected;
  final bool enabled;
  final bool busy;
  final InputDecoration? decoration;
  final VoidCallback? onSubmitted;
  final Widget? trailing;
  final int maxSuggestions;

  @override
  State<AirportAutocompleteField> createState() => _AirportAutocompleteFieldState();
}

class _AirportAutocompleteFieldState extends State<AirportAutocompleteField> {
  final _focusNode = FocusNode();
  Timer? _debounce;
  int _requestGen = 0;
  List<AirportEntry> _suggestions = [];
  bool _loadingSuggestions = false;
  bool _suppressSuggest = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(AirportAutocompleteField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      setState(() => _suggestions = []);
    } else if (widget.controller.text.trim().isNotEmpty) {
      _scheduleSuggest();
    }
  }

  void _onTextChanged() {
    if (_suppressSuggest) return;
    _scheduleSuggest();
  }

  void _scheduleSuggest() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), _runSuggest);
  }

  Future<void> _runSuggest() async {
    final query = widget.controller.text.trim();
    if (!widget.enabled || widget.busy || query.isEmpty || !_focusNode.hasFocus) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _loadingSuggestions = false;
        });
      }
      return;
    }

    final gen = ++_requestGen;
    setState(() => _loadingSuggestions = true);
    final items = await AirportResolver.suggest(query, limit: widget.maxSuggestions);
    if (!mounted || gen != _requestGen) return;
    setState(() {
      _loadingSuggestions = false;
      _suggestions = items;
    });
  }

  void _pick(AirportEntry entry) {
    _debounce?.cancel();
    _suppressSuggest = true;
    widget.controller.text = AirportResolver.displayLabel(
      entry,
      query: widget.controller.text.trim(),
      preferEnglish: L10n.of(context).isEn,
    );
    _suppressSuggest = false;
    setState(() => _suggestions = []);
    _focusNode.unfocus();
    widget.onSelected(entry);
  }

  void _clearSuggestions() => setState(() => _suggestions = []);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final showList = _focusNode.hasFocus && (_suggestions.isNotEmpty || _loadingSuggestions);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                enabled: widget.enabled && !widget.busy,
                decoration: widget.decoration,
                onSubmitted: (_) {
                  _clearSuggestions();
                  widget.onSubmitted?.call();
                },
                onTap: () {
                  if (widget.controller.text.trim().isNotEmpty) _scheduleSuggest();
                },
              ),
            ),
            if (widget.trailing != null) ...[
              const SizedBox(width: 8),
              widget.trailing!,
            ],
          ],
        ),
        if (showList) ...[
          const SizedBox(height: 4),
          Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: _loadingSuggestions && _suggestions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final a = _suggestions[i];
                        final query = widget.controller.text.trim();
                        return ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          leading: const Icon(Icons.flight_takeoff, size: 20),
                          title: Text(
                            AirportResolver.displayLabel(a, query: query, preferEnglish: l.isEn),
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            AirportResolver.displaySubtitle(a),
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: widget.busy ? null : () => _pick(a),
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
    );
  }
}
