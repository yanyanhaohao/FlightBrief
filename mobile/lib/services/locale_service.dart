import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import 'app_local_store.dart';

class LocaleService extends ChangeNotifier {
  LocaleService._();
  static final instance = LocaleService._();

  String _languageCode = 'zh';

  String get languageCode => _languageCode;
  Locale get locale => _languageCode == 'en' ? const Locale('en') : const Locale('zh', 'CN');
  AppStrings get strings => AppStrings(_languageCode);
  bool get isEnglish => _languageCode == 'en';

  Future<void> init() async {
    _languageCode = await AppLocalStore.instance.loadLanguageCode();
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await setLanguage(_languageCode == 'zh' ? 'en' : 'zh');
  }

  Future<void> setLanguage(String code) async {
    if (code != 'zh' && code != 'en') return;
    if (_languageCode == code) return;
    _languageCode = code;
    await AppLocalStore.instance.saveLanguageCode(code);
    notifyListeners();
  }
}
