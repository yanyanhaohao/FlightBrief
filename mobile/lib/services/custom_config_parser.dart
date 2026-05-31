import '../models/custom_route_template.dart';
import '../models/custom_waypoint.dart';

class CustomConfigParseResult {
  const CustomConfigParseResult({
    this.waypoints = const [],
    this.routes = const [],
    this.errors = const [],
  });

  final List<CustomWaypoint> waypoints;
  final List<CustomRouteTemplate> routes;
  final List<String> errors;

  bool get ok => errors.isEmpty;
}

class CustomConfigParser {
  static const maxRoutePoints = 5;
  static const maxRouteNameLen = 6;

  static CustomConfigParseResult parseWaypointsText(String text) {
    final errors = <String>[];
    final byId = <String, CustomWaypoint>{};
    var lineNo = 0;

    for (final rawLine in text.split('\n')) {
      lineNo++;
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final parts = _splitColumns(line);
      if (parts.length < 4) {
        errors.add('Waypoints line $lineNo: need ID, NAME, LAT, LON');
        continue;
      }

      final id = CustomWaypoint.normalizeId(parts[0]);
      if (!CustomWaypoint.idPattern.hasMatch(id)) {
        errors.add('Waypoints line $lineNo: invalid ID "$id" (use @ + 1–8 of A-Z 0-9 _)');
        continue;
      }

      final name = parts[1];
      final lat = double.tryParse(parts[2]);
      final lon = double.tryParse(parts[3]);
      if (lat == null || lon == null) {
        errors.add('Waypoints line $lineNo: invalid latitude/longitude');
        continue;
      }
      if (lat < -90 || lat > 90 || lon < -180 || lon > 180) {
        errors.add('Waypoints line $lineNo: lat/lon out of range');
        continue;
      }

      byId[id] = CustomWaypoint(id: id, name: name, lat: lat, lon: lon);
    }

    if (byId.isEmpty && errors.isEmpty) {
      errors.add('No waypoint rows found');
    }

    return CustomConfigParseResult(waypoints: byId.values.toList(), errors: errors);
  }

  static CustomConfigParseResult parseRoutesText(String text) {
    final errors = <String>[];
    final byId = <String, CustomRouteTemplate>{};

    String? currentId;
    String currentName = '';
    List<String> currentPoints = [];
    var lineNo = 0;

    void flushSection() {
      if (currentId == null) return;
      final id = currentId!;
      if (!CustomRouteTemplate.idPattern.hasMatch(id)) {
        errors.add('Route "$id": ID must be 1–6 chars (A-Z, 0-9, _)');
      } else if (currentName.isEmpty) {
        errors.add('Route "$id": missing name=');
      } else if (currentName.length > maxRouteNameLen) {
        errors.add('Route "$id": name "$currentName" exceeds $maxRouteNameLen characters');
      } else if (currentPoints.length < 2) {
        errors.add('Route "$id": need at least 2 points');
      } else if (currentPoints.length > maxRoutePoints) {
        errors.add('Route "$id": at most $maxRoutePoints points');
      } else {
        byId[id] = CustomRouteTemplate(id: id, name: currentName, pointRefs: List.from(currentPoints));
      }
      currentId = null;
      currentName = '';
      currentPoints = [];
    }

    for (final rawLine in text.split('\n')) {
      lineNo++;
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;

      final section = RegExp(r'^\[([A-Za-z0-9_]{1,6})\]$').firstMatch(line);
      if (section != null) {
        flushSection();
        currentId = section.group(1)!.toUpperCase();
        continue;
      }

      if (currentId == null) {
        errors.add('Line $lineNo: expected [ROUTE_ID] before $line');
        continue;
      }

      if (line.toLowerCase().startsWith('name=')) {
        currentName = line.substring(5).trim();
        continue;
      }

      if (line.toLowerCase().startsWith('points=')) {
        final body = line.substring(7).trim();
        currentPoints = _splitPointRefs(body);
        continue;
      }

      errors.add('Line $lineNo: unrecognized "$line"');
    }
    flushSection();

    if (byId.isEmpty && errors.isEmpty) {
      errors.add('No route sections found');
    }

    return CustomConfigParseResult(routes: byId.values.toList(), errors: errors);
  }

  static List<String> _splitColumns(String line) {
    if (line.contains('\t')) {
      return line.split('\t').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    }
    return line.split(',').map((s) => s.trim()).toList();
  }

  static List<String> _splitPointRefs(String body) {
    return body
        .replaceAll('→', ' ')
        .replaceAll(',', ' ')
        .split(RegExp(r'\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => CustomWaypoint.isCustomId(s) ? CustomWaypoint.normalizeId(s) : s.toUpperCase())
        .toList();
  }

  static String waypointsExample() => '''
# FlightBrief route waypoints v1
# ID, NAME, LAT, LON
@N001,华北报告点,39.9042,116.4074
@N002,东海入口,31.2000,123.5000
''';

  static String routesExample() => '''
# FlightBrief route plans v1
[BJSH01]
name=京沪
points=@N001 ZBAA ZSPD

[TEST1]
name=双点
points=ZGGG ZUCK
''';
}
