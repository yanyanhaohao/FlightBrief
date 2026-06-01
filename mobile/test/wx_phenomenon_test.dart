import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';
import 'package:taf_metar_mobile/l10n/wx_phenomenon.dart';

void main() {
  const zh = AppStrings('zh');
  const en = AppStrings('en');

  group('wxPhenomenon', () {
    test('basic phenomena zh/en', () {
      expect(explainWxPhenomenon('BR', isEn: false), '轻雾');
      expect(explainWxPhenomenon('FG', isEn: false), '雾');
      expect(explainWxPhenomenon('HZ', isEn: true), 'Haze');
      expect(explainWxPhenomenon('NSW', isEn: false), '无重要天气');
    });

    test('intensity and showers', () {
      expect(explainWxPhenomenon('-SHRA', isEn: false), '小阵雨');
      expect(explainWxPhenomenon('+SHRA', isEn: false), '强阵雨');
      expect(explainWxPhenomenon('SHRA', isEn: false), '阵雨');
      expect(explainWxPhenomenon('-SHRA', isEn: true), 'Light Rain showers');
      expect(explainWxPhenomenon('-RA', isEn: false), '小雨');
      expect(explainWxPhenomenon('+RA', isEn: true), 'Heavy Rain');
    });

    test('thunderstorm combinations', () {
      expect(explainWxPhenomenon('TSRA', isEn: false), '雷暴伴雨');
      expect(explainWxPhenomenon('-TSRA', isEn: false), '小雷暴伴雨');
      expect(explainWxPhenomenon('+TSRA', isEn: false), '强雷暴伴雨');
      expect(explainWxPhenomenon('TSSN', isEn: false), '雷暴伴雪');
    });

    test('freezing and blowing', () {
      expect(explainWxPhenomenon('FZRA', isEn: false), '冻雨');
      expect(explainWxPhenomenon('FZDZ', isEn: false), '冻毛毛雨');
      expect(explainWxPhenomenon('FZFG', isEn: false), '冻雾');
      expect(explainWxPhenomenon('BLSN', isEn: false), '吹雪');
      expect(explainWxPhenomenon('DRSN', isEn: false), '低吹雪');
    });

    test('fog modifiers', () {
      expect(explainWxPhenomenon('MIFG', isEn: false), '浅雾');
      expect(explainWxPhenomenon('BCFG', isEn: false), '碎雾');
      expect(explainWxPhenomenon('PRFG', isEn: false), '部分雾');
    });

    test('vicinity', () {
      expect(explainWxPhenomenon('VCTS', isEn: false), '附近雷暴');
      expect(explainWxPhenomenon('VCFC', isEn: true), 'Funnel cloud in vicinity');
    });

    test('mixed precipitation', () {
      expect(explainWxPhenomenon('RASN', isEn: false), '雨夹雪');
      expect(explainWxPhenomenon('SNRA', isEn: true), 'Rain and snow');
    });
  });

  group('weatherExplain', () {
    test('weatherExplain BR', () {
      expect(zh.weatherExplain('BR'), '轻雾');
      expect(en.weatherExplain('BR'), 'Mist');
    });

    test('weatherExplain multiple tokens', () {
      expect(zh.weatherExplain('TSRA BR'), '雷暴伴雨，轻雾');
      expect(zh.weatherExplain('-SHRA FG'), '小阵雨，雾');
      expect(en.weatherExplain('-RA FG'), 'Light Rain, Fog');
    });

    test('weatherExplain NSW and empty', () {
      expect(zh.weatherExplain('NSW'), '无重要天气');
      expect(zh.weatherExplain('—'), '—');
      expect(zh.weatherExplain(''), '');
    });
  });
}
