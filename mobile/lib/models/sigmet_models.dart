import '../l10n/app_strings.dart';

class GeoPoint {
  const GeoPoint({required this.lat, required this.lon});

  final double lat;
  final double lon;
}

class RouteWaypoint {
  RouteWaypoint({
    required this.icao,
    required this.label,
    required this.lat,
    required this.lon,
  });

  final String icao;
  final String label;
  final double lat;
  final double lon;

  GeoPoint get point => GeoPoint(lat: lat, lon: lon);

  factory RouteWaypoint.fromJson(Map<String, dynamic> j) => RouteWaypoint(
        icao: (j['icao'] as String).toUpperCase(),
        label: j['label'] as String? ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'icao': icao.toUpperCase(),
        'label': label,
        'lat': lat,
        'lon': lon,
      };
}

class SigmetReport {
  SigmetReport({
    required this.firId,
    required this.firName,
    required this.hazard,
    this.qualifier = '',
    required this.validFrom,
    required this.validTo,
    required this.coords,
    this.baseFt,
    this.topFt,
    this.rawText = '',
    this.receiptTime,
    this.seriesId = '',
    this.movementDir,
    this.movementSpd,
  });

  final String firId;
  final String firName;
  final String hazard;
  final String qualifier;
  final DateTime validFrom;
  final DateTime validTo;
  final List<GeoPoint> coords;
  final int? baseFt;
  final int? topFt;
  final String rawText;
  final DateTime? receiptTime;
  final String seriesId;
  final int? movementDir;
  final int? movementSpd;

  bool get isActive {
    final now = DateTime.now().toUtc();
    return !now.isBefore(validFrom) && now.isBefore(validTo);
  }
}

enum RouteMatchKind { waypointInside, routeCrosses }

class RouteSigmetMatch {
  RouteSigmetMatch({required this.sigmet, required this.kinds});

  final SigmetReport sigmet;
  final Set<RouteMatchKind> kinds;

  String kindSummary(AppStrings l) {
    final parts = <String>[];
    if (kinds.contains(RouteMatchKind.waypointInside)) parts.add(l.kindSummaryWaypointInside());
    if (kinds.contains(RouteMatchKind.routeCrosses)) parts.add(l.kindSummaryRouteCrosses());
    return parts.join(l.isEn ? '; ' : '；');
  }
}
