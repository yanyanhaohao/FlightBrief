import 'dart:math' as math;

import '../models/sigmet_models.dart';

/// Bounding boxes for route queries. Formats differ by AWC product.
enum AwcBboxFormat {
  /// isigmet: minLon,minLat,maxLon,maxLat
  lonLat,
  /// pirep: minLat,minLon,maxLat,maxLon
  latLon,
}

class RouteBbox {
  static List<String> forRoute(
    List<RouteWaypoint> waypoints,
    double padNm, {
    required AwcBboxFormat format,
  }) {
    final pad = padNm / 60.0;
    final boxes = <String>[];

    void addBox(double minLat, double maxLat, double minLon, double maxLon) {
      minLat = (minLat - pad).clamp(-90.0, 90.0);
      maxLat = (maxLat + pad).clamp(-90.0, 90.0);

      String fmt(double lo, double la, double hiLo, double hiLa) {
        return switch (format) {
          AwcBboxFormat.lonLat => '$lo,$la,$hiLo,$hiLa',
          AwcBboxFormat.latLon => '$la,$lo,$hiLa,$hiLo',
        };
      }

      if ((maxLon - minLon).abs() > 180) {
        final eastMin = math.max(minLon, maxLon);
        final westMax = math.min(minLon, maxLon);
        boxes.add(fmt(eastMin, minLat, 180, maxLat));
        boxes.add(fmt(-180, minLat, westMax, maxLat));
      } else {
        boxes.add(fmt(minLon - pad, minLat, maxLon + pad, maxLat));
      }
    }

    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final b = waypoints[i + 1];
      addBox(
        math.min(a.lat, b.lat),
        math.max(a.lat, b.lat),
        math.min(a.lon, b.lon),
        math.max(a.lon, b.lon),
      );
    }

    for (final w in waypoints) {
      addBox(w.lat, w.lat, w.lon, w.lon);
    }
    return boxes;
  }
}

/// Shared point-to-route distance helpers for corridor matching.
class RouteCorridor {
  static double minDistanceToRouteNm(List<RouteWaypoint> waypoints, GeoPoint p) {
    if (waypoints.length < 2) return double.infinity;
    var min = double.infinity;
    for (var i = 0; i < waypoints.length - 1; i++) {
      final d = _pointSegmentDistanceNm(p, waypoints[i].point, waypoints[i + 1].point);
      if (d < min) min = d;
    }
    for (final w in waypoints) {
      final d = _haversineNm(p, w.point);
      if (d < min) min = d;
    }
    return min;
  }

  static double routeProgressNm(List<RouteWaypoint> waypoints, GeoPoint target) {
    if (waypoints.length < 2) return 0;
    var cumulative = 0.0;
    var bestProgress = 0.0;
    var bestDist = double.infinity;

    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i].point;
      final b = waypoints[i + 1].point;
      final segLen = _haversineNm(a, b);
      final t = _projectOnSegment(a, b, target).clamp(0.0, 1.0);
      final proj = GeoPoint(
        lat: a.lat + (b.lat - a.lat) * t,
        lon: a.lon + (b.lon - a.lon) * t,
      );
      final d = _haversineNm(target, proj);
      if (d < bestDist) {
        bestDist = d;
        bestProgress = cumulative + segLen * t;
      }
      cumulative += segLen;
    }
    return bestProgress;
  }

  static double totalRouteLengthNm(List<RouteWaypoint> waypoints) {
    if (waypoints.length < 2) return 0;
    var total = 0.0;
    for (var i = 0; i < waypoints.length - 1; i++) {
      total += _haversineNm(waypoints[i].point, waypoints[i + 1].point);
    }
    return total;
  }

  /// [fraction] 0.0 = first waypoint, 1.0 = last waypoint (by distance along route).
  static GeoPoint pointAtRouteFraction(List<RouteWaypoint> waypoints, double fraction) {
    if (waypoints.isEmpty) return const GeoPoint(lat: 0, lon: 0);
    if (waypoints.length == 1) return waypoints.first.point;
    final t = fraction.clamp(0.0, 1.0);
    final total = totalRouteLengthNm(waypoints);
    if (total <= 0) return waypoints.first.point;
    var target = total * t;
    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i].point;
      final b = waypoints[i + 1].point;
      final segLen = _haversineNm(a, b);
      if (target <= segLen || i == waypoints.length - 2) {
        final segT = segLen <= 0 ? 0.0 : (target / segLen).clamp(0.0, 1.0);
        return GeoPoint(
          lat: a.lat + (b.lat - a.lat) * segT,
          lon: a.lon + (b.lon - a.lon) * segT,
        );
      }
      target -= segLen;
    }
    return waypoints.last.point;
  }

  /// Route vertices from departure to [fraction] along the great-circle polyline.
  static List<GeoPoint> flownPathToFraction(List<RouteWaypoint> waypoints, double fraction) {
    if (waypoints.isEmpty) return [];
    if (waypoints.length == 1 || fraction <= 0) return [waypoints.first.point];
    final out = <GeoPoint>[waypoints.first.point];
    final total = totalRouteLengthNm(waypoints);
    if (total <= 0) return out;
    var need = total * fraction.clamp(0.0, 1.0);
    for (var i = 0; i < waypoints.length - 1; i++) {
      final seg = _haversineNm(waypoints[i].point, waypoints[i + 1].point);
      if (need >= seg - 1e-6) {
        need -= seg;
        out.add(waypoints[i + 1].point);
      } else {
        out.add(pointAtRouteFraction(waypoints, fraction));
        break;
      }
    }
    return out;
  }

  /// Bearing in degrees (0 = north, clockwise) for plane icon rotation.
  static double bearingAtRouteFraction(List<RouteWaypoint> waypoints, double fraction) {
    if (waypoints.length < 2) return 0;
    final t = fraction.clamp(0.0, 1.0);
    final total = totalRouteLengthNm(waypoints);
    if (total <= 0) return 0;
    var target = total * t;
    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i].point;
      final b = waypoints[i + 1].point;
      final segLen = _haversineNm(a, b);
      if (target <= segLen || i == waypoints.length - 2) {
        return _bearingDeg(a, b);
      }
      target -= segLen;
    }
    final a = waypoints[waypoints.length - 2].point;
    final b = waypoints.last.point;
    return _bearingDeg(a, b);
  }

  static double _bearingDeg(GeoPoint a, GeoPoint b) {
    final lat1 = a.lat * math.pi / 180;
    final lat2 = b.lat * math.pi / 180;
    final dLon = (b.lon - a.lon) * math.pi / 180;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  static double _haversineNm(GeoPoint a, GeoPoint b) {
    const earthNm = 3440.065;
    final dLat = (b.lat - a.lat) * math.pi / 180;
    final dLon = (b.lon - a.lon) * math.pi / 180;
    final lat1 = a.lat * math.pi / 180;
    final lat2 = b.lat * math.pi / 180;
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) * math.cos(lat2) * math.sin(dLon / 2) * math.sin(dLon / 2);
    return 2 * earthNm * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
  }

  static double _projectOnSegment(GeoPoint a, GeoPoint b, GeoPoint p) {
    const earthNm = 3440.065;
    final latRad = p.lat * math.pi / 180;
    final ax = (a.lon * math.pi / 180) * (earthNm * math.cos(a.lat * math.pi / 180));
    final ay = a.lat * math.pi / 180 * earthNm;
    final bx = (b.lon * math.pi / 180) * (earthNm * math.cos(b.lat * math.pi / 180));
    final by = b.lat * math.pi / 180 * earthNm;
    final px = (p.lon * math.pi / 180) * (earthNm * math.cos(latRad));
    final py = p.lat * math.pi / 180 * earthNm;
    final dx = bx - ax, dy = by - ay;
    if (dx * dx + dy * dy < 1e-12) return 0;
    return ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy);
  }

  static double _pointSegmentDistanceNm(GeoPoint p, GeoPoint a, GeoPoint b) {
    const earthNm = 3440.065;
    final latRad = p.lat * math.pi / 180;
    final ax = (a.lon * math.pi / 180) * (earthNm * math.cos(a.lat * math.pi / 180));
    final ay = a.lat * math.pi / 180 * earthNm;
    final bx = (b.lon * math.pi / 180) * (earthNm * math.cos(b.lat * math.pi / 180));
    final by = b.lat * math.pi / 180 * earthNm;
    final px = (p.lon * math.pi / 180) * (earthNm * math.cos(latRad));
    final py = p.lat * math.pi / 180 * earthNm;
    final dx = bx - ax, dy = by - ay;
    final t = ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy + 1e-12);
    final tc = t.clamp(0.0, 1.0);
    final cx = ax + tc * dx, cy = ay + tc * dy;
    final ex = px - cx, ey = py - cy;
    return math.sqrt(ex * ex + ey * ey);
  }
}
