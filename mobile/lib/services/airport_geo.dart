import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/app_strings.dart';
import '../models/sigmet_models.dart';
import 'airport_resolver.dart';

const _awcAirport = 'https://aviationweather.gov/api/data/airport';

Future<RouteWaypoint?> airportEntryToWaypoint(
  AirportEntry entry,
  AirportGeoService geo, {
  bool preferEnglish = false,
}) async {
  if (entry.hasCoords) {
    return RouteWaypoint(
      icao: entry.icao,
      label: AirportResolver.displayLabel(entry, preferEnglish: preferEnglish),
      lat: entry.lat!,
      lon: entry.lon!,
    );
  }
  final pt = await geo.lookup(entry.icao);
  if (pt == null) return null;
  return RouteWaypoint(
    icao: entry.icao,
    label: AirportResolver.displayLabel(entry, preferEnglish: preferEnglish),
    lat: pt.lat,
    lon: pt.lon,
  );
}

class AirportGeoService {
  AirportGeoService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final _cache = <String, GeoPoint>{};

  Future<GeoPoint?> lookup(String icao) async {
    final code = icao.toUpperCase();
    if (_cache.containsKey(code)) return _cache[code];

    final local = await _lookupLocal(code);
    if (local != null) {
      _cache[code] = local;
      return local;
    }

    final awc = await _lookupAwc(code);
    if (awc != null) {
      _cache[code] = awc;
      return awc;
    }
    return null;
  }

  Future<GeoPoint?> _lookupLocal(String code) async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao(code);
    if (entry == null || !entry.hasCoords) return null;
    return GeoPoint(lat: entry.lat!, lon: entry.lon!);
  }

  Future<GeoPoint?> _lookupAwc(String code) async {
    try {
      final res = await _client
          .get(Uri.parse('$_awcAirport?ids=$code&format=json'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body) as List<dynamic>;
      if (list.isEmpty) return null;
      final m = list.first as Map<String, dynamic>;
      final lat = (m['lat'] as num?)?.toDouble();
      final lon = (m['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) return null;
      return GeoPoint(lat: lat, lon: lon);
    } catch (_) {
      return null;
    }
  }

  Future<RouteWaypoint?> resolveWaypoint(String raw, AppStrings l) async {
    final outcome = await AirportResolver.search(raw, l);
    if (!outcome.isResolved) return null;
    if (outcome.entry != null) {
      return airportEntryToWaypoint(outcome.entry!, this, preferEnglish: l.isEn);
    }
    final geo = await lookup(outcome.icao!);
    if (geo == null) return null;
    return RouteWaypoint(
      icao: outcome.icao!,
      label: outcome.icao!,
      lat: geo.lat,
      lon: geo.lon,
    );
  }
}
