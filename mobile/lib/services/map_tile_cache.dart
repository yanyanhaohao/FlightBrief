import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Persistent on-disk cache for map raster tiles.
class MapTileCache {
  MapTileCache._();
  static final instance = MapTileCache._();

  Directory? _root;
  static const _folder = 'map_tiles_v1';

  Future<void> ensureReady() async {
    if (_root != null) return;
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/$_folder');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    _root = dir;
  }

  File fileForKey(String key) {
    final root = _root;
    if (root == null) {
      throw StateError('MapTileCache not initialized');
    }
    final parts = key.split('_');
    if (parts.length != 3) {
      return File('${root.path}/misc/$key.png');
    }
    final z = parts[0];
    final sub = Directory('${root.path}/$z');
    if (!sub.existsSync()) sub.createSync(recursive: true);
    return File('${sub.path}/${parts[1]}_${parts[2]}.png');
  }

  Future<void> write(String key, List<int> bytes) async {
    if (bytes.length < 128) return;
    try {
      await ensureReady();
      final file = fileForKey(key);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    } catch (_) {}
  }

  Future<List<int>?> read(String key) async {
    try {
      await ensureReady();
      final file = fileForKey(key);
      if (!file.existsSync()) return null;
      final bytes = await file.readAsBytes();
      return bytes.length >= 128 ? bytes : null;
    } catch (_) {
      return null;
    }
  }
}
