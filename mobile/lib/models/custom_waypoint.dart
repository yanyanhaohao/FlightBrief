/// Route-only custom nav point (@ + short code). Not used for METAR/TAF.
class CustomWaypoint {
  const CustomWaypoint({
    required this.id,
    required this.name,
    required this.lat,
    required this.lon,
  });

  /// e.g. @N001 — always uppercase, starts with @
  final String id;
  final String name;
  final double lat;
  final double lon;

  static final idPattern = RegExp(r'^@[A-Z0-9_]{1,8}$');

  static bool isCustomId(String raw) {
    final t = raw.trim().toUpperCase();
    return idPattern.hasMatch(t);
  }

  static String normalizeId(String raw) {
    final t = raw.trim().toUpperCase();
    if (!t.startsWith('@')) return '@$t';
    return t;
  }

  String get displayLabel => name.isNotEmpty ? '$name · $id' : id;

  factory CustomWaypoint.fromJson(Map<String, dynamic> j) => CustomWaypoint(
        id: normalizeId(j['id'] as String),
        name: j['name'] as String? ?? '',
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': lat,
        'lon': lon,
      };
}
