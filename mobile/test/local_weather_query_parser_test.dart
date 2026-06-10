import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/services/local_weather_query_parser.dart';

void main() {
  group('extractCity', () {
    test('北京未来三天天气如何', () {
      expect(LocalWeatherQueryParser.extractCity('北京未来三天天气如何'), '北京');
    });

    test('北京明后天天气如何', () {
      expect(LocalWeatherQueryParser.extractCity('北京明后天天气如何'), '北京');
    });

    test('成都明天会下雨吗', () {
      expect(LocalWeatherQueryParser.extractCity('成都明天会下雨吗'), '成都');
    });

    test('上海空气质量怎么样', () {
      expect(
        LocalWeatherQueryParser.extractCity('上海空气质量怎么样', stripAirQualityTerms: true),
        '上海',
      );
    });
  });

  group('parse', () {
    test('北京明后天 -> forecast 3 days', () {
      final intent = LocalWeatherQueryParser.parse('北京明后天天气如何', english: false);
      expect(intent?.toolName, 'get_daily_forecast');
      expect(intent?.args['city'], '北京');
      expect(intent?.args['days'], 3);
    });

    test('成都明天会下雨吗 -> forecast', () {
      final intent = LocalWeatherQueryParser.parse('成都明天会下雨吗', english: false);
      expect(intent?.toolName, 'get_daily_forecast');
      expect(intent?.args['city'], '成都');
      expect(intent?.args['days'], 2);
    });

    test('北京未来三天 -> forecast 3 days', () {
      final intent = LocalWeatherQueryParser.parse('北京未来三天天气如何', english: false);
      expect(intent?.args['city'], '北京');
      expect(intent?.args['days'], 3);
    });
  });
}
