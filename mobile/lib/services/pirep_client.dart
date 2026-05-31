import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/pirep_models.dart';
import '../models/sigmet_models.dart';
import '../l10n/app_strings.dart';
import 'route_corridor.dart';
import 'route_fetch_progress.dart';

const _pirepUrl = 'https://aviationweather.gov/api/data/pirep';
const _userAgent = 'com.tafmetar.taf_metar_mobile';

class PirepClient {
  PirepClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<List<PirepReport>> fetchForRoute(
    List<RouteWaypoint> waypoints, {
    int ageHours = 6,
    double padNm = 200,
    RouteFetchProgress? onProgress,
    AppStrings? l,
  }) async {
    if (waypoints.length < 2) return [];
    final boxes = RouteBbox.forRoute(waypoints, padNm, format: AwcBboxFormat.latLon);
    final seen = <String, PirepReport>{};
    for (var i = 0; i < boxes.length; i++) {
      onProgress?.call(
        (i + 0.08) / boxes.length,
        l?.pirepSegment(i + 1, boxes.length) ?? 'PIREP ${i + 1}/${boxes.length}',
      );
      final batch = await _fetchBbox(boxes[i], ageHours: ageHours, l: l);
      for (final p in batch) {
        final key = '${p.rawOb}|${p.obsTime.millisecondsSinceEpoch}|${p.point.lat}|${p.point.lon}';
        seen[key] = p;
      }
      onProgress?.call(
        (i + 1) / boxes.length,
        l?.pirepSegment(i + 1, boxes.length) ?? 'PIREP ${i + 1}/${boxes.length}',
      );
    }
    onProgress?.call(1.0, l?.pirepDone ?? 'PIREP done');
    return seen.values.toList();
  }

  Future<List<PirepReport>> _fetchBbox(String bbox, {required int ageHours, AppStrings? l}) async {
    final uri = Uri.parse(_pirepUrl).replace(queryParameters: {
      'format': 'json',
      'bbox': bbox,
      'age': '$ageHours',
    });
    final res = await _getWithRetry(uri, l: l);
    if (res.statusCode == 204) return [];
    if (res.statusCode != 200) {
      throw Exception(_friendlyHttpError(res.statusCode, l));
    }
    final data = jsonDecode(res.body);
    if (data is! List) return [];
    return data.map((e) => _parse(e as Map<String, dynamic>)).whereType<PirepReport>().toList();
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
    throw Exception(strings.pirepNetworkTimeout);
  }

  String _friendlyHttpError(int code, AppStrings? l) {
    final strings = l ?? const AppStrings('zh');
    if (code == 504) return strings.pirepHttp504;
    if (code == 502 || code == 503) return strings.pirepHttpUnavailable(code);
    return strings.pirepRequestFailed(code);
  }

  PirepReport? _parse(Map<String, dynamic> m) {
    final lat = (m['lat'] as num?)?.toDouble();
    final lon = (m['lon'] as num?)?.toDouble();
    if (lat == null || lon == null) return null;

    final obsSec = m['obsTime'] as num?;
    if (obsSec == null) return null;

    DateTime? receipt;
    final rt = m['receiptTime']?.toString();
    if (rt != null && rt.isNotEmpty) {
      receipt = DateTime.tryParse(rt)?.toUtc();
    }

    return PirepReport(
      pirepType: m['pirepType']?.toString() ?? 'PIREP',
      point: GeoPoint(lat: lat, lon: lon),
      obsTime: DateTime.fromMillisecondsSinceEpoch(obsSec.toInt() * 1000, isUtc: true),
      receiptTime: receipt,
      icaoId: m['icaoId']?.toString() ?? '',
      acType: m['acType']?.toString() ?? '',
      fltLvl: (m['fltLvl'] as num?)?.toInt(),
      fltLvlType: m['fltLvlType']?.toString() ?? '',
      wxString: m['wxString']?.toString() ?? '',
      icgInt1: m['icgInt1']?.toString() ?? '',
      icgType1: m['icgType1']?.toString() ?? '',
      icgBas1: (m['icgBas1'] as num?)?.toInt(),
      icgTop1: (m['icgTop1'] as num?)?.toInt(),
      icgInt2: m['icgInt2']?.toString() ?? '',
      tbInt1: m['tbInt1']?.toString() ?? '',
      tbType1: m['tbType1']?.toString() ?? '',
      tbFreq1: m['tbFreq1']?.toString() ?? '',
      tbBas1: (m['tbBas1'] as num?)?.toInt(),
      tbTop1: (m['tbTop1'] as num?)?.toInt(),
      tbInt2: m['tbInt2']?.toString() ?? '',
      rawOb: m['rawOb']?.toString() ?? '',
    );
  }
}

class RoutePirepMatcher {
  static List<RoutePirepMatch> match({
    required List<RouteWaypoint> waypoints,
    required List<PirepReport> reports,
    double corridorNm = 50,
    int maxAgeHours = 6,
  }) {
    if (waypoints.length < 2) return [];
    final now = DateTime.now().toUtc();
    final out = <RoutePirepMatch>[];

    for (final r in reports) {
      final ageH = now.difference(r.obsTime).inMinutes / 60.0;
      if (ageH > maxAgeHours + 0.1) continue;

      final dist = RouteCorridor.minDistanceToRouteNm(waypoints, r.point);
      if (dist <= corridorNm) {
        out.add(RoutePirepMatch(report: r, distanceNm: dist));
      }
    }

    out.sort((a, b) {
      final pa = RouteCorridor.routeProgressNm(waypoints, a.report.point);
      final pb = RouteCorridor.routeProgressNm(waypoints, b.report.point);
      final cmp = pa.compareTo(pb);
      if (cmp != 0) return cmp;
      return b.report.obsTime.compareTo(a.report.obsTime);
    });
    return out;
  }
}
