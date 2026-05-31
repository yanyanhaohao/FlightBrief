import 'dart:math' as math;

import '../models/sigmet_models.dart';

/// Spread co-located PIREP markers so stacked reports remain visible on the map.
class PirepLayout {
  /// Group reports within ~1 NM (2 decimal degrees ≈ 1.1 km at mid-latitudes).
  static String locationKey(GeoPoint p) =>
      '${p.lat.toStringAsFixed(2)}|${p.lon.toStringAsFixed(2)}';

  /// Display positions for each match index; spreads clusters in a small circle.
  static List<GeoPoint> displayPoints(List<GeoPoint> actual) {
    if (actual.isEmpty) return [];
    final out = List<GeoPoint>.filled(actual.length, actual.first);
    final groups = <String, List<int>>{};

    for (var i = 0; i < actual.length; i++) {
      final key = locationKey(actual[i]);
      groups.putIfAbsent(key, () => []).add(i);
    }

    for (final indices in groups.values) {
      if (indices.length == 1) {
        out[indices[0]] = actual[indices[0]];
        continue;
      }
      final center = actual[indices[0]];
      for (var j = 0; j < indices.length; j++) {
        out[indices[j]] = _spread(center, j, indices.length);
      }
    }
    return out;
  }

  /// Map from match index → other indices at the same reported location.
  static Map<int, List<int>> siblingGroups(List<GeoPoint> actual) {
    final groups = <String, List<int>>{};
    for (var i = 0; i < actual.length; i++) {
      final key = locationKey(actual[i]);
      groups.putIfAbsent(key, () => []).add(i);
    }
    final out = <int, List<int>>{};
    for (final indices in groups.values) {
      for (final i in indices) {
        out[i] = indices;
      }
    }
    return out;
  }

  static int distinctLocationCount(List<GeoPoint> actual) {
    return actual.map(locationKey).toSet().length;
  }

  static GeoPoint _spread(GeoPoint center, int index, int count) {
    if (count <= 1) return center;
    // ~0.4 NM radius — enough to separate pins without leaving the corridor.
    const radiusDeg = 0.006;
    final angle = 2 * math.pi * index / count - math.pi / 2;
    final cosLat = math.cos(center.lat * math.pi / 180).clamp(0.2, 1.0);
    return GeoPoint(
      lat: center.lat + radiusDeg * math.cos(angle),
      lon: center.lon + radiusDeg * math.sin(angle) / cosLat,
    );
  }
}
