import 'dart:math' as math;

import '../models/sigmet_models.dart';

class RouteSigmetMatcher {
  /// Match [waypoints] route against active SIGMET polygons.
  static List<RouteSigmetMatch> match({
    required List<RouteWaypoint> waypoints,
    required List<SigmetReport> sigmets,
    double corridorNm = 50,
  }) {
    if (waypoints.length < 2) return [];
    final routeBbox = _expandBbox(_bboxOfPoints(waypoints.map((w) => w.point).toList()), corridorNm);
    final out = <RouteSigmetMatch>[];

    for (final sigmet in sigmets) {
      if (!_bboxIntersects(routeBbox, _bboxOfPoints(sigmet.coords))) continue;

      final kinds = <RouteMatchKind>{};
      for (final wp in waypoints) {
        if (pointInPolygon(wp.point, sigmet.coords)) {
          kinds.add(RouteMatchKind.waypointInside);
        }
      }

      for (var i = 0; i < waypoints.length - 1; i++) {
        final a = waypoints[i].point;
        final b = waypoints[i + 1].point;
        if (_segmentIntersectsPolygon(a, b, sigmet.coords, corridorNm: corridorNm)) {
          kinds.add(RouteMatchKind.routeCrosses);
        }
      }

      if (kinds.isNotEmpty) {
        out.add(RouteSigmetMatch(sigmet: sigmet, kinds: kinds));
      }
    }

    return sortByRouteOrder(waypoints, out);
  }

  /// Number SIGMETs along the flown route: first waypoint → last waypoint.
  static List<RouteSigmetMatch> sortByRouteOrder(
    List<RouteWaypoint> waypoints,
    List<RouteSigmetMatch> matches,
  ) {
    final sorted = List<RouteSigmetMatch>.from(matches);
    sorted.sort((a, b) {
      final pa = routeProgressNm(waypoints, a.sigmet.coords);
      final pb = routeProgressNm(waypoints, b.sigmet.coords);
      final cmp = pa.compareTo(pb);
      if (cmp != 0) return cmp;
      return a.sigmet.validFrom.compareTo(b.sigmet.validFrom);
    });
    return sorted;
  }

  /// Distance in NM from route start to the closest point on the route polyline
  /// to this SIGMET polygon (used for along-track ordering).
  static double routeProgressNm(List<RouteWaypoint> waypoints, List<GeoPoint> poly) {
    if (waypoints.length < 2) return 0;
    final target = polygonCentroid(poly);
    var cumulative = 0.0;
    var bestProgress = 0.0;
    var bestDist = double.infinity;

    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i].point;
      final b = waypoints[i + 1].point;
      final segLen = haversineNm(a, b);
      final t = _projectOnSegment(a, b, target).clamp(0.0, 1.0);
      final proj = GeoPoint(
        lat: a.lat + (b.lat - a.lat) * t,
        lon: a.lon + (b.lon - a.lon) * t,
      );
      final d = haversineNm(target, proj);
      if (d < bestDist) {
        bestDist = d;
        bestProgress = cumulative + segLen * t;
      }
      cumulative += segLen;
    }
    return bestProgress;
  }

  static GeoPoint polygonCentroid(List<GeoPoint> coords) {
    var lat = 0.0, lon = 0.0;
    for (final c in coords) {
      lat += c.lat;
      lon += c.lon;
    }
    return GeoPoint(lat: lat / coords.length, lon: lon / coords.length);
  }

  /// First polygon containing [point], or null.
  static int? findMatchIndexAtPoint(List<RouteSigmetMatch> matches, GeoPoint point) {
    for (var i = 0; i < matches.length; i++) {
      if (pointInPolygon(point, matches[i].sigmet.coords)) return i;
    }
    return null;
  }

  /// Nearest SIGMET by centroid when tap is near but not inside polygon.
  static int? findNearestMatchIndex(
    List<RouteSigmetMatch> matches,
    GeoPoint point, {
    double maxNm = 120,
  }) {
    var bestI = -1;
    var bestD = maxNm;
    for (var i = 0; i < matches.length; i++) {
      final c = polygonCentroid(matches[i].sigmet.coords);
      final d = haversineNm(point, c);
      if (d < bestD) {
        bestD = d;
        bestI = i;
      }
    }
    return bestI >= 0 ? bestI : null;
  }

  static bool pointInPolygon(GeoPoint p, List<GeoPoint> poly) {
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final xi = poly[i].lon, yi = poly[i].lat;
      final xj = poly[j].lon, yj = poly[j].lat;
      final intersect = ((yi > p.lat) != (yj > p.lat)) &&
          (p.lon < (xj - xi) * (p.lat - yi) / (yj - yi + 1e-12) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  static double haversineNm(GeoPoint a, GeoPoint b) {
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

  static bool _segmentIntersectsPolygon(GeoPoint a, GeoPoint b, List<GeoPoint> poly, {required double corridorNm}) {
    if (pointInPolygon(a, poly) || pointInPolygon(b, poly)) return true;
    for (var i = 0; i < poly.length; i++) {
      final c = poly[i];
      final d = poly[(i + 1) % poly.length];
      if (_segmentsIntersect(a, b, c, d)) return true;
    }
    const steps = 12;
    for (var s = 0; s <= steps; s++) {
      final t = s / steps;
      final p = GeoPoint(lat: a.lat + (b.lat - a.lat) * t, lon: a.lon + (b.lon - a.lon) * t);
      if (pointInPolygon(p, poly)) return true;
      if (_minDistanceToPolygonNm(p, poly) <= corridorNm) return true;
    }
    return false;
  }

  static double _minDistanceToPolygonNm(GeoPoint p, List<GeoPoint> poly) {
    var min = double.infinity;
    for (var i = 0; i < poly.length; i++) {
      final c = poly[i];
      final d = poly[(i + 1) % poly.length];
      final dist = _pointSegmentDistanceNm(p, c, d);
      if (dist < min) min = dist;
    }
    return min;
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

  static bool _segmentsIntersect(GeoPoint p1, GeoPoint p2, GeoPoint p3, GeoPoint p4) {
    double cross(GeoPoint o, GeoPoint a, GeoPoint b) =>
        (a.lon - o.lon) * (b.lat - o.lat) - (a.lat - o.lat) * (b.lon - o.lon);

    final d1 = cross(p3, p4, p1);
    final d2 = cross(p3, p4, p2);
    final d3 = cross(p1, p2, p3);
    final d4 = cross(p1, p2, p4);
    return (d1 * d2 < 0) && (d3 * d4 < 0);
  }

  static _Bbox _bboxOfPoints(List<GeoPoint> pts) {
    var minLat = pts.first.lat, maxLat = pts.first.lat;
    var minLon = pts.first.lon, maxLon = pts.first.lon;
    for (final p in pts) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lon < minLon) minLon = p.lon;
      if (p.lon > maxLon) maxLon = p.lon;
    }
    return _Bbox(minLat, maxLat, minLon, maxLon);
  }

  static _Bbox _expandBbox(_Bbox b, double nm) {
    final d = nm / 60;
    return _Bbox(b.minLat - d, b.maxLat + d, b.minLon - d, b.maxLon + d);
  }

  static bool _bboxIntersects(_Bbox a, _Bbox b) {
    return a.minLat <= b.maxLat && a.maxLat >= b.minLat && a.minLon <= b.maxLon && a.maxLon >= b.minLon;
  }
}

class _Bbox {
  _Bbox(this.minLat, this.maxLat, this.minLon, this.maxLon);
  final double minLat, maxLat, minLon, maxLon;
}
