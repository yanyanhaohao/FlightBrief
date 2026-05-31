import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../services/custom_config_parser.dart';
import '../services/custom_route_store.dart';

class ImportRouteConfigScreen extends StatefulWidget {
  const ImportRouteConfigScreen({super.key});

  @override
  State<ImportRouteConfigScreen> createState() => _ImportRouteConfigScreenState();
}

class _ImportRouteConfigScreenState extends State<ImportRouteConfigScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _waypointsText = TextEditingController();
  final _routesText = TextEditingController();
  String? _preview;
  List<String> _errors = [];
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _waypointsText.dispose();
    _routesText.dispose();
    super.dispose();
  }

  void _loadExampleWaypoints() {
    _waypointsText.text = CustomConfigParser.waypointsExample();
    setState(() {
      _preview = null;
      _errors = [];
    });
  }

  void _loadExampleRoutes() {
    _routesText.text = CustomConfigParser.routesExample();
    setState(() {
      _preview = null;
      _errors = [];
    });
  }

  void _validate() {
    final l = L10n.of(context);
    if (_tabs.index == 0) {
      final r = CustomConfigParser.parseWaypointsText(_waypointsText.text);
      setState(() {
        _errors = r.errors;
        _preview = r.ok ? l.importPreviewWaypoints(r.waypoints.length) : null;
      });
    } else {
      final r = CustomConfigParser.parseRoutesText(_routesText.text);
      setState(() {
        _errors = r.errors;
        _preview = r.ok ? l.importPreviewRoutes(r.routes.length) : null;
      });
    }
  }

  Future<void> _import() async {
    final l = L10n.of(context);
    setState(() => _importing = true);
    try {
      if (_tabs.index == 0) {
        final r = CustomConfigParser.parseWaypointsText(_waypointsText.text);
        if (!r.ok) {
          setState(() {
            _errors = r.errors;
            _preview = null;
          });
          return;
        }
        await RouteCustomData.waypoints.importMerge(r.waypoints);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.importWaypointsDone(r.waypoints.length))),
          );
          Navigator.pop(context, true);
        }
      } else {
        final r = CustomConfigParser.parseRoutesText(_routesText.text);
        if (!r.ok) {
          setState(() {
            _errors = r.errors;
            _preview = null;
          });
          return;
        }
        await RouteCustomData.routes.importMerge(r.routes);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l.importRoutesDone(r.routes.length))),
          );
          Navigator.pop(context, true);
        }
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.importRouteConfigTitle),
        bottom: TabBar(
          controller: _tabs,
          onTap: (_) => setState(() {
            _preview = null;
            _errors = [];
          }),
          tabs: [
            Tab(text: l.importTabWaypoints),
            Tab(text: l.importTabRoutes),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _editor(
            l: l,
            controller: _waypointsText,
            help: l.importWaypointsHelp,
            onExample: _loadExampleWaypoints,
          ),
          _editor(
            l: l,
            controller: _routesText,
            help: l.importRoutesHelp,
            onExample: _loadExampleRoutes,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_preview != null)
                Text(_preview!, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
              if (_errors.isNotEmpty) ...[
                for (final e in _errors)
                  Text(e, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13)),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(onPressed: _importing ? null : _validate, child: Text(l.importValidate)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _importing ? null : _import,
                      child: _importing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l.importConfirm),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _editor({
    required AppStrings l,
    required TextEditingController controller,
    required String help,
    required VoidCallback onExample,
  }) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(help, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        TextButton.icon(onPressed: onExample, icon: const Icon(Icons.description_outlined), label: Text(l.importLoadExample)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: 16,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: l.importPasteHint,
          ),
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
      ],
    );
  }
}
