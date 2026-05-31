import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/app_strings.dart';
import 'screens/query_screen.dart';
import 'services/locale_service.dart';
import 'services/map_tile_cache.dart';
import 'services/weather_alert_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await MapTileCache.instance.ensureReady();
  } catch (_) {}
  try {
    await LocaleService.instance.init();
  } catch (_) {}
  try {
    await WeatherAlertService.instance.init();
  } catch (_) {}
  runApp(const TafMetarApp());
}

class TafMetarApp extends StatefulWidget {
  const TafMetarApp({super.key});

  @override
  State<TafMetarApp> createState() => _TafMetarAppState();
}

class _TafMetarAppState extends State<TafMetarApp> {
  @override
  void initState() {
    super.initState();
    LocaleService.instance.addListener(_onLocale);
  }

  @override
  void dispose() {
    LocaleService.instance.removeListener(_onLocale);
    super.dispose();
  }

  void _onLocale() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final locale = LocaleService.instance;
    return L10n(
      strings: locale.strings,
      child: MaterialApp(
        title: locale.strings.appName,
        locale: locale.locale,
        supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1E3A5F)),
          useMaterial3: true,
        ),
        home: const QueryScreen(guestMode: true),
      ),
    );
  }
}
