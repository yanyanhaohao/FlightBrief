import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/l10n/app_strings.dart';

void main() {
  const zh = AppStrings('zh');
  const en = AppStrings('en');

  test('6000 meters value only zh', () {
    expect(zh.visibilityValue('6000'), '6000 米');
    expect(zh.visibilityValue('6000'), isNot(startsWith('能见度')));
  });

  test('P6SM in Chinese', () {
    final text = zh.visibilityValue('P6SM');
    expect(text, contains('大于'));
    expect(text, contains('6'));
    expect(text, contains('英里'));
    expect(text, contains('公里'));
    expect(text, isNot(contains('P6SM')));
  });

  test('6SM and 9999', () {
    expect(zh.visibilityValue('6SM'), contains('6 英里'));
    expect(zh.visibilityValue('9999'), '10 公里或以上');
  });

  test('M1/4SM', () {
    expect(zh.visibilityValue('M1/4SM'), contains('小于'));
    expect(zh.visibilityValue('M1/4SM'), contains('1/4'));
  });

  test('P6SM in English', () {
    expect(en.visibilityValue('P6SM'), contains('Greater than'));
    expect(en.visibilityValue('P6SM'), contains('6'));
    expect(en.visibilityValue('P6SM'), isNot(startsWith('Visibility')));
  });
}
