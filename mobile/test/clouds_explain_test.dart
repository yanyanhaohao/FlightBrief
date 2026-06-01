import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';

void main() {
  const zh = AppStrings('zh');
  const en = AppStrings('en');

  test('cloudsExplain CAVOK', () {
    expect(zh.cloudsExplain('CAVOK'), contains('净空'));
    expect(en.cloudsExplain('CAVOK'), contains('Ceiling and visibility OK'));
  });

  test('cloudsExplain multi layers zh', () {
    final text = zh.cloudsExplain('FEW020 SCT040 BKN080');
    expect(text, contains('少云'));
    expect(text, contains('2000'));
    expect(text, contains('散云'));
    expect(text, contains('4000'));
    expect(text, contains('多云'));
  });

  test('cloudsExplain NSC SKC CLR', () {
    expect(zh.cloudsExplain('NSC'), contains('无显著云'));
    expect(zh.cloudsExplain('SKC'), contains('晴空'));
    expect(zh.cloudsExplain('CLR'), contains('无云'));
  });
}
