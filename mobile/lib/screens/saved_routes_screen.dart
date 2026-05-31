import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/saved_route.dart';
import '../services/saved_routes_store.dart';

class SavedRoutesScreen extends StatefulWidget {
  const SavedRoutesScreen({super.key, required this.routes, this.onChanged});

  final SavedRoutesStore routes;
  final VoidCallback? onChanged;

  @override
  State<SavedRoutesScreen> createState() => _SavedRoutesScreenState();
}

class _SavedRoutesScreenState extends State<SavedRoutesScreen> {
  bool _loading = true;
  String? _error;
  List<SavedRoute> _items = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.routes.list();
      setState(() => _items = items);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _remove(SavedRoute route) async {
    try {
      await widget.routes.remove(route.id);
      await _reload();
      widget.onChanged?.call();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.savedRoutesTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l.savedRoutesNote,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          Text(l.myRoutes, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (_items.isEmpty)
            Text(l.noSavedRoutes, style: Theme.of(context).textTheme.bodyMedium)
          else
            ..._items.map(
              (r) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.bookmark, color: Colors.blue),
                  title: Text(r.name.isNotEmpty ? r.name : r.summary),
                  subtitle: Text(l.routeSubtitle(r.summary, r.corridorNm.round())),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: l.delete,
                    onPressed: () => _remove(r),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
