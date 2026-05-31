import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/custom_waypoint.dart';
import '../services/route_point_resolver.dart';

/// Route-section search: airports + custom @ waypoints (not used for METAR).
class RoutePointSearchField extends StatefulWidget {
  const RoutePointSearchField({
    super.key,
    required this.controller,
    required this.resolver,
    required this.onSelected,
    this.enabled = true,
    this.busy = false,
  });

  final TextEditingController controller;
  final RoutePointResolver resolver;
  final ValueChanged<RoutePointOption> onSelected;
  final bool enabled;
  final bool busy;

  @override
  State<RoutePointSearchField> createState() => _RoutePointSearchFieldState();
}

class _RoutePointSearchFieldState extends State<RoutePointSearchField> {
  final _focusNode = FocusNode();
  Timer? _debounce;
  int _requestGen = 0;
  List<RoutePointOption> _suggestions = [];
  bool _loading = false;
  bool _suppress = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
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
    if (_suppress) return;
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
          _loading = false;
        });
      }
      return;
    }

    final gen = ++_requestGen;
    setState(() => _loading = true);
    final l = L10n.of(context);
    final items = await widget.resolver.suggest(query, l);
    if (!mounted || gen != _requestGen) return;
    setState(() {
      _loading = false;
      _suggestions = items;
    });
  }

  void _pick(RoutePointOption option) {
    _debounce?.cancel();
    _suppress = true;
    widget.controller.text = option.title(L10n.of(context));
    _suppress = false;
    setState(() => _suggestions = []);
    _focusNode.unfocus();
    widget.onSelected(option);
  }

  Future<void> _addFromField() async {
    final l = L10n.of(context);
    final text = widget.controller.text.trim();
    if (text.isEmpty) return;

    final items = await widget.resolver.suggest(text, l, limit: 30);
    final upper = text.toUpperCase();
    for (final o in items) {
      if (o.code(l) == upper) {
        widget.controller.clear();
        widget.onSelected(o);
        return;
      }
    }

    if (CustomWaypoint.isCustomId(text)) {
      final norm = CustomWaypoint.normalizeId(text);
      for (final o in items) {
        if (o.kind == RoutePointKind.customWaypoint && o.waypoint!.id == norm) {
          widget.controller.clear();
          widget.onSelected(o);
          return;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final showList = _focusNode.hasFocus && (_suggestions.isNotEmpty || _loading);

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
                decoration: InputDecoration(
                  hintText: l.routePointSearchHint,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) => _addFromField(),
                onTap: () {
                  if (widget.controller.text.trim().isNotEmpty) _scheduleSuggest();
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: widget.enabled && !widget.busy ? _addFromField : null,
              tooltip: l.addRouteWaypoint,
              icon: widget.busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add),
            ),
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
              child: _loading && _suggestions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(
                        child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final o = _suggestions[i];
                        return ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          leading: Icon(
                            o.kind == RoutePointKind.customWaypoint ? Icons.place : Icons.flight_takeoff,
                            size: 20,
                          ),
                          title: Text(o.title(l), style: const TextStyle(fontSize: 14)),
                          subtitle: Text(o.subtitle(l), style: const TextStyle(fontSize: 12)),
                          onTap: widget.busy ? null : () => _pick(o),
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
