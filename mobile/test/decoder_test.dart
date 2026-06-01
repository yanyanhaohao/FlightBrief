import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';
import 'package:taf_metar_mobile/services/decoder.dart';

void main() {
  group('METAR raw decode', () {
    test('ZBAA MPS wind, CAVOK, temp/dew, QNH', () {
      const raw = 'METAR ZBAA 010700Z 19007MPS 160V220 CAVOK 36/10 Q1003 NOSIG';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'ZBAA');

      expect(m.wind, '190°/7 m/s (160–220°)');
      expect(m.visibility, 'CAVOK');
      expect(m.clouds, 'CAVOK');
      expect(m.temperature, '36 °C');
      expect(m.dewpoint, '10 °C');
      expect(m.altimeter, '1003 hPa');
      expect(m.trend, 'NOSIG');
    });

    test('US altimeter Axxxx shows inHg', () {
      const raw = 'METAR KJFK 011751Z 28008KT 10SM CLR 22/12 A3012';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'KJFK');
      expect(m.altimeter, '30.12 inHg');
    });

    test('VRB wind in Chinese', () {
      const raw = 'METAR ZSPD 010700Z VRB03KT 9999 SKC';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'ZSPD');
      expect(m.wind, '风向不定，3 kt');
    });

    test('VRB wind in English', () {
      const raw = 'METAR ZSPD 010700Z VRB03KT 9999 SKC';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'ZSPD', languageCode: 'en');
      expect(m.wind, 'Variable direction, 3 kt');
    });

    test('KT wind with gust', () {
      const raw = 'METAR ZSPD 010700Z 27015G25KT 9999 FEW020 28/22 Q1012';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'ZSPD');

      expect(m.wind, '270°/15 kt 阵风25 kt');
      expect(m.visibility, '9999');
      expect(m.clouds, 'FEW020');
      expect(m.temperature, '28 °C');
    });

    test('KT wind gust in English', () {
      const raw = 'METAR ZSPD 010700Z 27015G25KT 9999 FEW020 28/22 Q1012';
      final m = decodeMetarFromAwc({'rawOb': raw}, 'ZSPD', languageCode: 'en');
      expect(m.wind, '270°/15 kt gust 25 kt');
    });
  });

  group('TAF raw decode', () {
    test('ZBAA TAF does not misparse valid period as visibility', () {
      const raw =
          'TAF ZBAA 010303Z 0106/0212 19004MPS CAVOK TX36/0106Z TX37/0206Z TN22/0121Z';
      final t = decodeTafFromAwc({'rawTAF': raw}, 'ZBAA');

      expect(t.visibility, isNot('0106'));
      expect(t.visibility, 'CAVOK');
      expect(t.wind, '190°/4 m/s');
      expect(t.clouds, 'CAVOK');
      expect(t.changeGroups, contains('TX36/0106Z'));
      expect(t.changeGroups, contains('TN22/0121Z'));
    });

    test('TAF with TEMPO change group', () {
      const raw =
          'TAF ZGGG 010000Z 0100/0206 06008KT 8000 SCT030 TEMPO 0106/0112 4000 TSRA';
      final t = decodeTafFromAwc({'rawTAF': raw}, 'ZGGG');

      expect(t.visibility, '8000');
      expect(t.clouds, 'SCT030');
      expect(t.changeGroups.any((g) => g.startsWith('TEMPO')), isTrue);
    });

    test('KLAX TAF extracts FMddhhmm change groups', () {
      const raw =
          'TAF KLAX 012058Z 0121/0224 25012KT P6SM FEW025 FM020300 25006KT P6SM BKN010 FM020600 VRB03KT P6SM BKN008 FM021800 25006KT P6SM SCT012 FM022100 26012KT P6SM SCT250';
      final t = decodeTafFromAwc({'rawTAF': raw}, 'KLAX');

      expect(t.changeGroups.length, 4);
      expect(t.changeGroups.first.startsWith('FM020300'), isTrue);
      expect(t.changeGroups[1].startsWith('FM020600'), isTrue);
      expect(t.wind, '250°/12 kt');
      expect(t.clouds, contains('FEW025'));
    });
  });

  group('AWC JSON merge', () {
    test('CAVOK in raw overrides mis-parsed AWC visibility', () {
      const raw = 'TAF ZBAA 010303Z 0106/0212 19004MPS CAVOK TX36/0106Z';
      final t = decodeTafFromAwc({
        'rawTAF': raw,
        'visib': '0106',
        'wdir': 190,
        'wspd': 4,
      }, 'ZBAA');

      expect(t.visibility, 'CAVOK');
      expect(t.clouds, 'CAVOK');
    });

    test('AWC decimal altim with A in raw uses inHg from raw', () {
      const raw = 'METAR KLAX 011753Z 25008KT 10SM FEW250 22/12 A3012';
      final m = decodeMetarFromAwc({
        'rawOb': raw,
        'altim': 1014.6,
        'wdir': 250,
        'wspd': 8,
      }, 'KLAX');
      expect(m.altimeter, '30.12 inHg');
    });

    test('AWC decimal altim hPa', () {
      const raw = 'METAR ZBAA 010700Z 19007MPS CAVOK 36/10 Q1003';
      final m = decodeMetarFromAwc({'rawOb': raw, 'altim': 1003.2}, 'ZBAA');
      expect(m.altimeter, '1003 hPa');
    });

    test('AWC structured fields kept when valid', () {
      const raw = 'METAR ZBAA 010700Z 19007MPS CAVOK 36/10 Q1003';
      final m = decodeMetarFromAwc({
        'rawOb': raw,
        'wdir': 190,
        'wspd': 7,
        'temp': 36,
        'dewp': 10,
        'visib': '9999',
        'fltCat': 'VFR',
      }, 'ZBAA');

      expect(m.visibility, 'CAVOK');
      expect(m.flightRules, 'VFR');
      expect(m.temperature, '36 °C');
    });

    test('MPS raw wind beats AWC knots; meters beat AWC SM decimal', () {
      const raw = 'METAR ZBAA 012130Z VRB01MPS 8000 NSC 22/19 Q1002 NOSIG';
      final m = decodeMetarFromAwc({
        'rawOb': raw,
        'wdir': 180,
        'wspd': 2,
        'visib': '4.97',
        'temp': 22,
        'dewp': 19,
        'fltCat': 'VFR',
      }, 'ZBAA');

      expect(m.wind, '风向不定，1 m/s');
      expect(m.visibility, '8000');
      expect(const AppStrings('zh').visibilityValue(m.visibility), '8000 米');
    });

    test('rawOb CAVOK beats AWC visib decimal', () {
      const raw = 'METAR ZBAA 012200Z VRB01MPS CAVOK 23/20 Q1002 NOSIG';
      final m = decodeMetarFromAwc({
        'rawOb': raw,
        'wspd': 2,
        'visib': '6+',
        'temp': 23,
        'dewp': 20,
        'clouds': [],
        'cover': 'CAVOK',
      }, 'ZBAA');

      expect(m.wind, '风向不定，1 m/s');
      expect(m.visibility, 'CAVOK');
      expect(m.clouds, 'CAVOK');
      expect(m.obsTime, contains('22:00'));
    });

    test('KT raw wind beats AWC knots', () {
      const raw = 'METAR KJFK 011751Z 28008KT 10SM CLR 22/12 A3012';
      final m = decodeMetarFromAwc({
        'rawOb': raw,
        'wdir': 270,
        'wspd': 10,
      }, 'KJFK');

      expect(m.wind, '280°/8 kt');
    });
  });
}
