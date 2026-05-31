import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/sigmet_models.dart';
import '../l10n/app_strings.dart';
import 'route_fetch_progress.dart';
import 'route_corridor.dart';

const _isigmetUrl = 'https://aviationweather.gov/api/data/isigmet';
const _userAgent = 'TAF-METAR-Mobile/0.1 (SIGMET route check)';

class SigmetClient {
  SigmetClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Fetch SIGMET for [waypoints] using route bounding boxes (smaller, faster than global).
  Future<List<SigmetReport>> fetchForRoute(
    List<RouteWaypoint> waypoints, {
    int hours = 12,
    double padNm = 200,
    RouteFetchProgress? onProgress,
    AppStrings? l,
  }) async {
    if (waypoints.length < 2) return fetchActive(hours: hours);
    final boxes = RouteBbox.forRoute(waypoints, padNm, format: AwcBboxFormat.lonLat);
    final seen = <String, SigmetReport>{};
    for (var i = 0; i < boxes.length; i++) {
      onProgress?.call(
        (i + 0.08) / boxes.length,
        l?.sigmetSegment(i + 1, boxes.length) ?? 'SIGMET ${i + 1}/${boxes.length}',
      );
      final batch = await _fetchBbox(boxes[i], hours: hours, l: l);
      for (final s in batch) {
        final key = '${s.firId}|${s.seriesId}|${s.validFrom.millisecondsSinceEpoch}';
        seen[key] = s;
      }
      onProgress?.call(
        (i + 1) / boxes.length,
        l?.sigmetSegment(i + 1, boxes.length) ?? 'SIGMET ${i + 1}/${boxes.length}',
      );
    }
    onProgress?.call(1.0, l?.sigmetDone ?? 'SIGMET done');
    return seen.values.toList();
  }

  Future<List<SigmetReport>> fetchActive({int hours = 12}) async {
    return _fetchBbox(null, hours: hours);
  }

  Future<List<SigmetReport>> _fetchBbox(String? bbox, {required int hours, AppStrings? l}) async {
    final params = <String, String>{'format': 'json', 'hours': '$hours'};
    if (bbox != null) params['bbox'] = bbox;

    final uri = Uri.parse(_isigmetUrl).replace(queryParameters: params);
    final res = await _getWithRetry(uri, l: l);
    if (res.statusCode == 204) return [];
    if (res.statusCode != 200) {
      throw Exception(_friendlyHttpError(res.statusCode, l));
    }
    final data = jsonDecode(res.body);
    if (data is! List) return [];
    return data.map((e) => _parse(e as Map<String, dynamic>)).whereType<SigmetReport>().toList();
  }

  Future<http.Response> _getWithRetry(Uri uri, {AppStrings? l}) async {
    final strings = l ?? const AppStrings('zh');
    Object? last;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        final res = await _client
            .get(uri, headers: {'User-Agent': _userAgent})
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 502 || res.statusCode == 503 || res.statusCode == 504) {
          last = Exception(_friendlyHttpError(res.statusCode, l));
          if (attempt < 3) {
            await Future<void>.delayed(Duration(seconds: attempt * 2));
            continue;
          }
          throw last as Exception;
        }
        return res;
      } catch (e) {
        last = e;
        if (attempt < 3) {
          await Future<void>.delayed(Duration(seconds: attempt * 2));
          continue;
        }
      }
    }
    if (last is Exception) throw last;
    throw Exception(strings.sigmetNetworkTimeout);
  }

  String _friendlyHttpError(int code, AppStrings? l) {
    final strings = l ?? const AppStrings('zh');
    if (code == 504) return strings.sigmetHttp504;
    if (code == 502 || code == 503) return strings.sigmetHttpUnavailable(code);
    return strings.sigmetRequestFailed(code);
  }

  SigmetReport? _parse(Map<String, dynamic> m) {
    final coords = _parseCoords(m['coords']);
    if (coords.length < 3) return null;

    final fromSec = m['validTimeFrom'] as num?;
    final toSec = m['validTimeTo'] as num?;
    if (fromSec == null || toSec == null) return null;

    DateTime? receipt;
    final rt = m['receiptTime']?.toString();
    if (rt != null && rt.isNotEmpty) {
      receipt = DateTime.tryParse(rt)?.toUtc();
    }

    return SigmetReport(
      firId: m['firId']?.toString() ?? '',
      firName: m['firName']?.toString() ?? '',
      hazard: m['hazard']?.toString() ?? '',
      qualifier: m['qualifier']?.toString() ?? '',
      validFrom: DateTime.fromMillisecondsSinceEpoch(fromSec.toInt() * 1000, isUtc: true),
      validTo: DateTime.fromMillisecondsSinceEpoch(toSec.toInt() * 1000, isUtc: true),
      coords: coords,
      baseFt: (m['base'] as num?)?.toInt(),
      topFt: (m['top'] as num?)?.toInt(),
      rawText: m['rawSigmet']?.toString() ?? '',
      receiptTime: receipt,
      seriesId: m['seriesId']?.toString() ?? '',
      movementDir: _asInt(m['dir']),
      movementSpd: _asInt(m['spd']),
    );
  }

  int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    final s = v.toString().trim();
    if (s.isEmpty || s == 'UNK' || s == '-') return null;
    return int.tryParse(s);
  }

  List<GeoPoint> _parseCoords(dynamic raw) {
    if (raw is! List) return [];
    // AREAS: nested list of polygons — use the first ring with valid points.
    if (raw.isNotEmpty && raw.first is List) {
      for (final ring in raw) {
        if (ring is List) {
          final pts = _parseCoordList(ring);
          if (pts.length >= 3) return pts;
        }
      }
      return [];
    }
    return _parseCoordList(raw);
  }

  List<GeoPoint> _parseCoordList(List<dynamic> list) {
    final out = <GeoPoint>[];
    for (final c in list) {
      if (c is! Map) continue;
      final lat = (c['lat'] as num?)?.toDouble();
      final lon = (c['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) continue;
      out.add(GeoPoint(lat: lat, lon: lon));
    }
    return out;
  }

}
