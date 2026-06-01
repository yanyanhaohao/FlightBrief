import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';
import 'package:taf_metar_mobile/services/taf_narrator.dart';

void main() {
  const zh = AppStrings('zh');
  const en = AppStrings('en');

  test('TEMPO group in Chinese', () {
    const raw = 'TEMPO 0106/0112 4000 TSRA';
    final text = TafNarrator.narrate(raw, zh);
    expect(text, contains('短时变化'));
    expect(text, contains('4000 米'));
    expect(text, contains('雷暴伴雨'));
    expect(text, isNot(contains('TEMPO')));
  });

  test('BECMG in Chinese', () {
    const raw = 'BECMG 0110/0112 18010KT 9999';
    final text = TafNarrator.narrate(raw, zh);
    expect(text, contains('临近转变'));
  });

  test('TX/TN extremes in Chinese', () {
    expect(TafNarrator.narrate('TX36/0106Z', zh), '最高气温 36 °C，出现于 1日06:00（UTC）');
    expect(TafNarrator.narrate('TN22/0121Z', zh), '最低气温 22 °C，出现于 1日21:00（UTC）');
  });

  test('BECMG and FM in English', () {
    final becmg = TafNarrator.narrate('BECMG 0110/0112 18010KT 9999', en);
    expect(becmg, contains('Becoming'));
    expect(becmg, contains('Wind 180'));

    final fm = TafNarrator.narrate('FM0414 18010KT CAVOK', en);
    expect(fm, contains('From'));
    expect(fm, contains('Ceiling and visibility OK'));
  });

  test('PROB TEMPO in Chinese', () {
    const raw = 'PROB40 TEMPO 1206/1212 5000 SHRA';
    final text = TafNarrator.narrate(raw, zh);
    expect(text, contains('发生概率40%'));
    expect(text, contains('短时变化'));
    expect(text, contains('阵雨'));
  });

  test('PROB30 in Chinese', () {
    const raw = 'PROB30 1212/1218 3000 BR';
    final text = TafNarrator.narrate(raw, zh);
    expect(text, contains('发生概率30%'));
  });

  test('KLAX FM groups narrated in Chinese', () {
    const fm1 = 'FM020300 25006KT P6SM BKN010';
    const fm2 = 'FM020600 VRB03KT P6SM BKN008';

    final text1 = TafNarrator.narrate(fm1, zh);
    expect(text1, contains('自 2日03:00（UTC） 起'));
    expect(text1, contains('多云'));
    expect(text1, isNot(contains('FM020300')));

    final text2 = TafNarrator.narrate(fm2, zh);
    expect(text2, contains('风向不定'));
  });

  test('VRB in TAF change group zh', () {
    const raw = 'TEMPO 0106/0112 VRB03KT 4000 BR';
    final text = TafNarrator.narrate(raw, zh);
    expect(text, contains('风向不定'));
  });
}
