/// Imported route plan (route-only). Points resolved at load time.
class CustomRouteTemplate {
  const CustomRouteTemplate({
    required this.id,
    required this.name,
    required this.pointRefs,
  });

  /// 1–6 chars [A-Z0-9_]
  final String id;
  /// Display name, up to 6 characters
  final String name;
  final List<String> pointRefs;

  static final idPattern = RegExp(r'^[A-Z0-9_]{1,6}$');

  String get summary => pointRefs.join(' → ');

  factory CustomRouteTemplate.fromJson(Map<String, dynamic> j) => CustomRouteTemplate(
        id: (j['id'] as String).toUpperCase(),
        name: j['name'] as String? ?? '',
        pointRefs: (j['pointRefs'] as List<dynamic>).map((e) => e.toString().trim()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'pointRefs': pointRefs,
      };
}
