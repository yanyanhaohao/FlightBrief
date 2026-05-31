import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/favorite.dart';
import 'auth_server_config.dart';
import 'token_storage.dart';

/// 默认真机地址；可在登录页修改并保存，无需重装 APK。
/// 模拟器可用 http://10.0.2.2:5984
const String kAuthBaseUrl = kDefaultAuthBaseUrl;

const Duration _authTimeout = Duration(seconds: 15);

class AuthApi {
  AuthApi({TokenStorage? storage}) : _storage = storage ?? TokenStorage();

  final TokenStorage _storage;

  Future<String> get baseUrl => AuthServerConfig.instance.load();

  Future<void> setBaseUrl(String url) => AuthServerConfig.instance.save(url);

  /// Returns null if OK, otherwise error message.
  Future<String?> testConnection() async {
    try {
      final root = await baseUrl;
      final res = await http
          .get(Uri.parse('$root/health'))
          .timeout(_authTimeout, onTimeout: _onTimeout);
      if (res.statusCode == 200) return null;
      return '服务器响应异常 (${res.statusCode})';
    } catch (e) {
      return _cleanError(e);
    }
  }

  Future<void> register(String username, String password) async {
    final root = await baseUrl;
    final res = await http
        .post(
          Uri.parse('$root/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 200) {
      throw Exception(_msg(res));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    await _storage.write(data['access_token'] as String);
  }

  Future<void> login(String username, String password) async {
    final root = await baseUrl;
    final res = await http
        .post(
          Uri.parse('$root/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 200) {
      throw Exception(_msg(res));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    await _storage.write(data['access_token'] as String);
  }

  Future<Map<String, dynamic>> me() async {
    final token = await _storage.read();
    if (token == null || token.isEmpty) {
      throw Exception('未登录');
    }
    final root = await baseUrl;
    final res = await http
        .get(
          Uri.parse('$root/auth/me'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 200) {
      throw Exception(_msg(res));
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _storage.delete();
  }

  Future<bool> hasToken() async {
    final t = await _storage.read();
    return t != null && t.isNotEmpty;
  }

  Future<List<FavoriteAirport>> listFavorites() async {
    final root = await baseUrl;
    final res = await http
        .get(
          Uri.parse('$root/user/favorites'),
          headers: await _authHeaders(),
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 200) throw Exception(_msg(res));
    final list = jsonDecode(res.body) as List<dynamic>;
    return list.map((e) => FavoriteAirport.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> addFavorite(String icao, {String label = ''}) async {
    final root = await baseUrl;
    final res = await http
        .post(
          Uri.parse('$root/user/favorites'),
          headers: await _authHeaders(),
          body: jsonEncode({'icao': icao.toUpperCase(), 'label': label}),
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 200 && res.statusCode != 201) throw Exception(_msg(res));
  }

  Future<void> removeFavorite(String icao) async {
    final root = await baseUrl;
    final res = await http
        .delete(
          Uri.parse('$root/user/favorites/${icao.toUpperCase()}'),
          headers: await _authHeaders(),
        )
        .timeout(_authTimeout, onTimeout: _onTimeout);
    if (res.statusCode != 204) throw Exception(_msg(res));
  }

  Future<Map<String, String>> _authHeaders() async {
    final token = await _storage.read();
    if (token == null || token.isEmpty) throw Exception('未登录');
    return {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'};
  }

  String _msg(http.Response res) {
    try {
      final m = jsonDecode(res.body) as Map<String, dynamic>;
      return m['detail']?.toString() ?? '请求失败 (${res.statusCode})';
    } catch (_) {
      return '请求失败 (${res.statusCode})';
    }
  }

  static Future<http.Response> _onTimeout() {
    throw Exception('连接服务器超时，请稍后再试');
  }

  static String _cleanError(Object e) {
    var s = e.toString();
    if (s.startsWith('Exception: ')) s = s.substring('Exception: '.length);
    return s;
  }
}
