import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:taf_metar_mobile/l10n/app_strings.dart';
import 'package:taf_metar_mobile/services/airport_geo.dart';
import 'package:taf_metar_mobile/services/airport_resolver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('RCAY has local coordinates in catalog', () async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao('RCAY');
    expect(entry, isNotNull);
    expect(entry!.hasCoords, isTrue);
    expect(entry.lat, isNotNull);
    expect(entry.lon, isNotNull);
  });

  test('airportEntryToWaypoint uses catalog coords without AWC', () async {
    final entry = AirportEntry(
      icao: 'RCAY',
      name: 'Gangshan Air Force Base',
      lat: 22.7931,
      lon: 120.2837,
    );
    final wp = await airportEntryToWaypoint(
      entry,
      AirportGeoService(client: _FailingClient()),
      preferEnglish: false,
    );
    expect(wp, isNotNull);
    expect(wp!.icao, 'RCAY');
    expect(wp.lat, closeTo(22.7931, 0.0001));
    expect(wp.lon, closeTo(120.2837, 0.0001));
  });

  test('RCAY route waypoint resolves from local catalog', () async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao('RCAY');
    expect(entry, isNotNull);

    final wp = await airportEntryToWaypoint(
      entry!,
      AirportGeoService(client: _FailingClient()),
      preferEnglish: false,
    );
    expect(wp, isNotNull);
    expect(wp!.lat, isNonZero);
    expect(wp.lon, isNonZero);
  });

  test('lookup falls back to local when AWC unavailable', () async {
    final geo = AirportGeoService(client: _FailingClient());
    final pt = await geo.lookup('RCAY');
    expect(pt, isNotNull);
    expect(pt!.lat, isNonZero);
    expect(pt.lon, isNonZero);
  });
}

class _FailingClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw StateError('network disabled');
  }
}
