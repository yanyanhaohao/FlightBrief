import 'sigmet_models.dart';

class SavedRoute {
  const SavedRoute({
    required this.id,
    required this.name,
    required this.waypoints,
    this.corridorNm = 50,
  });

  final String id;
  final String name;
  final List<RouteWaypoint> waypoints;
  final double corridorNm;

  String get summary =>
      waypoints.map((w) => w.icao).join(' → ');

  factory SavedRoute.fromJson(Map<String, dynamic> j) => SavedRoute(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        waypoints: (j['waypoints'] as List<dynamic>)
            .map((e) => RouteWaypoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        corridorNm: (j['corridorNm'] as num?)?.toDouble() ?? 50,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'waypoints': waypoints.map((w) => w.toJson()).toList(),
        'corridorNm': corridorNm,
      };
}
