import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taf_metar_mobile/models/custom_route_template.dart';
import 'package:taf_metar_mobile/models/custom_waypoint.dart';
import 'package:taf_metar_mobile/services/custom_config_parser.dart';

/// Backend master copies live at repo root:
///   backend/data/route_config/custom_waypoints.json
///   backend/data/route_config/custom_route_templates.json
///
/// On device they are copied into app documents by import UI, or adb push to:
///   /data/user/0/com.tafmetar.taf_metar_mobile/app_flutter/
File _backendConfigFile(String name) {
  final mobileDir = Directory.current.path;
  return File('$mobileDir/../backend/data/route_config/$name');
}

List<CustomWaypoint> _loadWaypointsFromJson(File file) {
  final j = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final list = j['waypoints'] as List<dynamic>? ?? [];
  return list.map((e) => CustomWaypoint.fromJson(e as Map<String, dynamic>)).toList();
}

List<CustomRouteTemplate> _loadRoutesFromJson(File file) {
  final j = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final list = j['routes'] as List<dynamic>? ?? [];
  return list.map((e) => CustomRouteTemplate.fromJson(e as Map<String, dynamic>)).toList();
}

void main() {
  test('backend custom_waypoints.json loads and validates', () {
    final file = _backendConfigFile('custom_waypoints.json');
    expect(file.existsSync(), isTrue, reason: 'Place file at backend/data/route_config/custom_waypoints.json');

    final waypoints = _loadWaypointsFromJson(file);
    expect(waypoints.length, greaterThanOrEqualTo(2));

    for (final w in waypoints) {
      expect(CustomWaypoint.idPattern.hasMatch(w.id), isTrue, reason: w.id);
      expect(w.lat, inInclusiveRange(-90, 90));
      expect(w.lon, inInclusiveRange(-180, 180));
    }

    final byId = {for (final w in waypoints) w.id: w};
    expect(byId['@N001']?.name, '华北报告点');
  });

  test('backend custom_route_templates.json loads and refs resolve against waypoints', () {
    final wpFile = _backendConfigFile('custom_waypoints.json');
    final rtFile = _backendConfigFile('custom_route_templates.json');
    expect(rtFile.existsSync(), isTrue);

    final waypoints = _loadWaypointsFromJson(wpFile);
    final byId = {for (final w in waypoints) w.id: w};
    final routes = _loadRoutesFromJson(rtFile);

    expect(routes.any((r) => r.id == 'BJSH01'), isTrue);

    for (final route in routes) {
      expect(CustomRouteTemplate.idPattern.hasMatch(route.id), isTrue);
      expect(route.name.length, lessThanOrEqualTo(CustomConfigParser.maxRouteNameLen));
      expect(route.pointRefs.length, inInclusiveRange(2, CustomConfigParser.maxRoutePoints));

      for (final ref in route.pointRefs) {
        if (CustomWaypoint.isCustomId(ref)) {
          expect(byId.containsKey(CustomWaypoint.normalizeId(ref)), isTrue, reason: '${route.id} missing $ref');
        } else {
          expect(ref, matches(RegExp(r'^[A-Z0-9]{3,4}$')));
        }
      }
    }

    final bj = routes.firstWhere((r) => r.id == 'BJSH01');
    expect(bj.pointRefs, ['@N001', 'ZBAA', 'ZSPD']);
    expect(byId['@N001']!.lat, closeTo(39.9042, 0.0001));
  });

  test('text import examples round-trip to same JSON shape', () {
    final wpResult = CustomConfigParser.parseWaypointsText(CustomConfigParser.waypointsExample());
    expect(wpResult.ok, isTrue, reason: wpResult.errors.join('; '));

    final rtResult = CustomConfigParser.parseRoutesText(CustomConfigParser.routesExample());
    expect(rtResult.ok, isTrue, reason: rtResult.errors.join('; '));

    final wpJson = wpResult.waypoints.map((w) => w.toJson()).toList();
    final rtJson = rtResult.routes.map((r) => r.toJson()).toList();

    expect(wpJson.any((j) => j['id'] == '@N001'), isTrue);
    expect(rtJson.any((j) => j['id'] == 'BJSH01'), isTrue);
  });
}
