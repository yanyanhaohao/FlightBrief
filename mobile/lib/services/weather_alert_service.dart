import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../models/favorite.dart';
import '../models/weather_models.dart';
import 'app_local_store.dart';
import 'decoder.dart';
import 'awc_record_picker.dart';

const _awcMetar = 'https://aviationweather.gov/api/data/metar';
const _userAgent = 'TAF-METAR-Mobile/0.1 (Flutter; weather alerts)';
const _channelId = 'weather_alerts';
const _channelName = '关注机场天气';

/// FAA flight category severity (higher = worse).
int flightCategoryRank(String? cat) {
  switch (cat?.toUpperCase()) {
    case 'LIFR':
      return 4;
    case 'IFR':
      return 3;
    case 'MVFR':
      return 2;
    case 'VFR':
      return 1;
    default:
      return 0;
  }
}

class WeatherAlertService {
  WeatherAlertService._();
  static final WeatherAlertService instance = WeatherAlertService._();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications.initialize(
      const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: (_) {},
    );
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: '关注机场 METAR 出现重要天气或恶化时提醒',
            importance: Importance.high,
          ),
        );
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    await init();
    final android = _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Returns number of notifications sent.
  Future<int> checkFavorites({List<FavoriteAirport>? favorites}) async {
    await init();
    if (!await AppLocalStore.instance.weatherAlertsEnabled()) return 0;

    final items = favorites ?? await AppLocalStore.instance.loadFavoritesCache();
    if (items.isEmpty) return 0;

    final state = await AppLocalStore.instance.loadWatchState();
    var sent = 0;

    for (final fav in items) {
      try {
        final metar = await _fetchMetar(fav.icao);
        if (metar == null) continue;

        final code = fav.icao.toUpperCase();
        final prev = state[code] as Map<String, dynamic>?;
        final shouldNotify = _shouldNotify(metar, prev);

        state[code] = {
          'obsTime': metar.obsTime,
          'flightRules': metar.flightRules,
          'raw': metar.raw,
          'rank': flightCategoryRank(metar.flightRules),
        };

        if (shouldNotify) {
          await _showNotification(fav, metar);
          sent++;
        }
      } catch (e) {
        debugPrint('weather alert check failed ${fav.icao}: $e');
      }
    }

    await AppLocalStore.instance.saveWatchState(state);
    return sent;
  }

  bool _shouldNotify(DecodedMetar metar, Map<String, dynamic>? prev) {
    if (!_isSignificant(metar)) return false;

    if (prev == null) return true;

    final prevObs = prev['obsTime']?.toString() ?? '';
    if (prevObs != metar.obsTime) return true;

    final prevRank = (prev['rank'] as num?)?.toInt() ?? flightCategoryRank(prev['flightRules']?.toString());
    final nowRank = flightCategoryRank(metar.flightRules);
    return nowRank > prevRank;
  }

  bool _isSignificant(DecodedMetar metar) {
    final rank = flightCategoryRank(metar.flightRules);
    if (rank >= 2) return true; // MVFR and worse

    final raw = metar.raw.toUpperCase();
    if (raw.isEmpty) return false;

    const patterns = [
      ' TS',
      'TS ',
      '+RA',
      '+SN',
      'FG ',
      ' FZ',
      'SQ ',
      'FC ',
      'SS ',
      'DS ',
      'GR ',
      'GS ',
      'VA ',
      'SHRA',
      'SHSN',
      'VCTS',
    ];
    for (final p in patterns) {
      if (raw.contains(p.trim()) || raw.contains(' $p') || raw.contains('${p.trim()} ')) {
        return true;
      }
    }
    // Simpler token scan
    final tokens = raw.split(RegExp(r'\s+'));
    const sig = {'TS', 'VCTS', '+RA', '+SN', 'FG', 'SQ', 'FC', 'SS', 'DS', 'GR', 'GS', 'VA', 'FZRA', 'FZDZ', 'SHRA', 'SHSN'};
    for (final t in tokens) {
      if (sig.contains(t)) return true;
      if (t.startsWith('+') && t.length > 2) return true;
    }
    return false;
  }

  Future<void> _showNotification(FavoriteAirport fav, DecodedMetar metar) async {
    final name = fav.label.isNotEmpty ? fav.label : fav.icao;
    final wx = metar.weather != '—' ? ' · ${metar.weather}' : '';
    final vis = metar.visibility != '—' ? ' · 能见度 ${metar.visibility}' : '';
    final body = '${metar.flightRules}$wx$vis\n${metar.wind} · ${metar.clouds}';

    await _notifications.show(
      fav.icao.hashCode & 0x7fffffff,
      '重要天气 · $name',
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: '关注机场 METAR 重要天气',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  Future<DecodedMetar?> _fetchMetar(String icao) async {
    final uri = Uri.parse(_awcMetar).replace(queryParameters: {
      'ids': icao.toUpperCase(),
      'format': 'json',
      'hours': '2',
    });
    final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 25));
    if (res.statusCode == 204) return null;
    if (res.statusCode != 200) return null;

    final body = jsonDecode(res.body);
    List<dynamic> list;
    if (body is List) {
      list = body;
    } else if (body is Map && body['data'] is List) {
      list = body['data'] as List;
    } else {
      return null;
    }
    if (list.isEmpty) return null;
    final rec = pickLatestMetarRecord(list);
    if (rec == null) return null;
    return decodeMetarFromAwc(rec, icao);
  }
}
