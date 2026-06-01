import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/services/awc_record_picker.dart';

void main() {
  test('pickLatestMetarRecord chooses newest obsTime', () {
    final list = [
      {
        'icaoId': 'ZBAA',
        'obsTime': 1000,
        'rawOb': 'METAR ZBAA 010100Z OLD',
      },
      {
        'icaoId': 'ZBAA',
        'obsTime': 2000,
        'rawOb': 'METAR ZBAA 010200Z NEW',
      },
    ];

    final picked = pickLatestMetarRecord(list);
    expect(picked?['rawOb'], contains('NEW'));
  });

  test('pickLatestTafRecord chooses newest issueTime', () {
    final list = [
      {
        'icaoId': 'ZBAA',
        'issueTime': '2026-06-01T10:00:00.000Z',
        'rawTAF': 'TAF OLD',
      },
      {
        'icaoId': 'ZBAA',
        'issueTime': '2026-06-01T12:00:00.000Z',
        'rawTAF': 'TAF NEW',
      },
    ];

    final picked = pickLatestTafRecord(list);
    expect(picked?['rawTAF'], 'TAF NEW');
  });
}
