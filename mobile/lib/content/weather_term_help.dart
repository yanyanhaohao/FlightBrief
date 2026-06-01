import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

class WeatherTermHelp {
  static void showCavok(BuildContext context) {
    final l = L10n.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.cavokHelpTitle),
        content: SingleChildScrollView(child: Text(l.cavokHelpBody)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.isEn ? 'OK' : '知道了')),
        ],
      ),
    );
  }
}
