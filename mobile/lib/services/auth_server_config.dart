import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 发布前改成你的公网服务器地址，例如 https://api.example.com
const String kDefaultAuthBaseUrl = 'http://192.168.1.23:5984';

/// Persisted auth server URL (documents dir). Edit on login screen without rebuilding APK.
class AuthServerConfig {
  AuthServerConfig._();
  static final AuthServerConfig instance = AuthServerConfig._();

  static const _fileName = 'auth_server.json';
  String? _cached;

  Future<String> load() async {
    if (_cached != null) return _cached!;
    try {
      final file = await _file();
      if (await file.exists()) {
        final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final url = (j['baseUrl'] as String? ?? '').trim();
        if (url.startsWith('http://') || url.startsWith('https://')) {
          _cached = url.replaceAll(RegExp(r'/+$'), '');
          return _cached!;
        }
      }
    } catch (_) {}
    _cached = kDefaultAuthBaseUrl;
    return _cached!;
  }

  Future<void> save(String baseUrl) async {
    final url = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    _cached = url;
    final file = await _file();
    await file.writeAsString(jsonEncode({'baseUrl': url}));
  }

  Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/$_fileName');
  }
}
