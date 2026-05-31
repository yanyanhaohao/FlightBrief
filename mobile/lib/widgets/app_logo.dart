import 'package:flutter/material.dart';

/// App logo from v1 APK artwork (pure geometry).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.18),
      child: Image.asset(
        'assets/logo_master.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
