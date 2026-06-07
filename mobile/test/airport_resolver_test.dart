import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';
import 'package:taf_metar_mobile/services/airport_resolver.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const zh = AppStrings('zh');

  test('高雄 resolves to RCKH only', () async {
    final result = await AirportResolver.search('高雄', zh);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCKH');
  });

  test('高雄 suggestions prefer RCKH', () async {
    final items = await AirportResolver.suggest('高雄');
    expect(items.length, 1);
    expect(items.first.icao, 'RCKH');
  });

  test('KHH IATA still resolves to RCKH', () async {
    final result = await AirportResolver.search('KHH', zh);
    expect(result.icao, 'RCKH');
  });

  test('RCAY ICAO direct lookup still allowed', () async {
    final result = await AirportResolver.search('RCAY', zh);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCAY');
  });

  test('Kaohsiung English city query prefers RCKH', () async {
    const en = AppStrings('en');
    final result = await AirportResolver.search('Kaohsiung', en);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCKH');
  });

  test('澎湖 resolves to RCQC', () async {
    final result = await AirportResolver.search('澎湖', zh);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCQC');
  });

  test('澎湖 suggestions include RCQC', () async {
    final items = await AirportResolver.suggest('澎湖');
    expect(items.any((a) => a.icao == 'RCQC'), isTrue);
  });

  test('台南 resolves to RCNN', () async {
    final result = await AirportResolver.search('台南', zh);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCNN');
  });

  test('Tainan English resolves to RCNN', () async {
    const en = AppStrings('en');
    final result = await AirportResolver.search('Tainan', en);
    expect(result.isResolved, isTrue);
    expect(result.icao, 'RCNN');
  });

  test('ZSWX AWC no-data message has no generic alternate', () async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao('ZSWX');
    expect(entry, isNotNull);
    final msg = await AirportResolver.awcNoDataMessage('ZSWX', zh, entry: entry);
    expect(msg, '暂无 ZSWX 的 METAR/TAF。');
    expect(msg, isNot(contains('高雄')));
    expect(msg, isNot(contains('该城市')));
  });

  test('RCAY AWC no-data suggests Kaohsiung main airport only', () async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao('RCAY');
    expect(entry, isNotNull);
    final msg = await AirportResolver.awcNoDataMessage('RCAY', zh, entry: entry);
    expect(msg, contains('暂无 RCAY'));
    expect(msg, contains('可改查高雄主要机场'));
    expect(msg, contains('KHH / RCKH'));
    expect(msg, isNot(contains('该城市')));
  });

  test('RCKH AWC no-data is plain even with peers in metro', () async {
    final cat = await AirportCatalog.load();
    final entry = cat.byIcao('RCKH');
    expect(entry, isNotNull);
    final msg = await AirportResolver.awcNoDataMessage('RCKH', zh, entry: entry);
    expect(msg, '暂无 RCKH 的 METAR/TAF。');
  });
}
