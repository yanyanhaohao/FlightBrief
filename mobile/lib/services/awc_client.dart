import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/app_strings.dart';
import '../models/weather_models.dart';
import 'airport_resolver.dart';
import 'decoder.dart';
import 'awc_record_picker.dart';

const _awcMetar = 'https://aviationweather.gov/api/data/metar';
const _awcTaf = 'https://aviationweather.gov/api/data/taf';
const _userAgent = 'TAF-METAR-Mobile/0.1 (Flutter; aviation weather query)';

class AwcClient {
  Future<({WeatherBundle bundle, String? resolveNote})> fetchByIcao(
    String icao, {
    String? resolveNote,
    AppStrings? l,
    AirportEntry? entry,
  }) async {
    final strings = l ?? const AppStrings('zh');
    final code = icao.toUpperCase();

    final metarJson = await _getList(_awcMetar, code, strings);
    final tafJson = await _getList(_awcTaf, code, strings);

    DecodedMetar? metar;
    final metarRec = pickLatestMetarRecord(metarJson);
    if (metarRec != null) {
      metar = decodeMetarFromAwc(metarRec, code, languageCode: strings.languageCode);
    }

    DecodedTaf? taf;
    final tafRec = pickLatestTafRecord(tafJson);
    if (tafRec != null) {
      taf = decodeTafFromAwc(tafRec, code, languageCode: strings.languageCode);
    }

    if (metar == null && taf == null) {
      throw StateError(await AirportResolver.awcNoDataMessage(code, strings, entry: entry));
    }

    return (bundle: WeatherBundle(metar: metar, taf: taf), resolveNote: resolveNote);
  }

  Future<List<dynamic>> _getList(String url, String icao, AppStrings strings) async {
    final uri = Uri.parse(url).replace(queryParameters: {
      'ids': icao,
      'format': 'json',
      'hours': '2',
    });
    try {
      final res = await http.get(uri, headers: {'User-Agent': _userAgent}).timeout(const Duration(seconds: 30));
      if (res.statusCode == 204) return [];
      if (res.statusCode != 200) {
        throw StateError(strings.awcRequestFailed(res.statusCode));
      }
      final body = jsonDecode(res.body);
      if (body is List) return body;
      if (body is Map && body['data'] is List) return body['data'] as List;
      return [];
    } catch (e) {
      if (e is StateError) rethrow;
      throw StateError(strings.networkError);
    }
  }
}
