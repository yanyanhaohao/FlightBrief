import 'package:flutter/material.dart';

Color aqiColor(int? aqi) {
  if (aqi == null) return Colors.grey;
  if (aqi <= 50) return const Color(0xFF43A047);
  if (aqi <= 100) return const Color(0xFFF9A825);
  if (aqi <= 150) return const Color(0xFFFB8C00);
  if (aqi <= 200) return const Color(0xFFE53935);
  return const Color(0xFF8E24AA);
}
