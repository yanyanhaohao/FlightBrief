import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/sigmet_models.dart';
import '../services/route_corridor.dart';

/// Plane icon moving along the route as [progress] advances.
class RouteQueryPlaneMarker extends StatefulWidget {
  const RouteQueryPlaneMarker({
    super.key,
    required this.waypoints,
    required this.progress,
  });

  final List<RouteWaypoint> waypoints;
  final double progress;

  @override
  State<RouteQueryPlaneMarker> createState() => _RouteQueryPlaneMarkerState();
}

class _RouteQueryPlaneMarkerState extends State<RouteQueryPlaneMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _displayProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
    _animation = AlwaysStoppedAnimation(widget.progress);
    _displayProgress = widget.progress;
  }

  @override
  void didUpdateWidget(RouteQueryPlaneMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress != oldWidget.progress) {
      _animation = Tween<double>(
        begin: _displayProgress,
        end: widget.progress.clamp(0.0, 1.0),
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
      _controller.forward(from: 0).whenComplete(() {
        if (mounted) _displayProgress = widget.progress.clamp(0.0, 1.0);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.waypoints.length < 2) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final t = _animation.value.clamp(0.0, 1.0);
        final pt = RouteCorridor.pointAtRouteFraction(widget.waypoints, t);
        final bearing = RouteCorridor.bearingAtRouteFraction(widget.waypoints, t);
        return MarkerLayer(
          markers: [
            Marker(
              point: LatLng(pt.lat, pt.lon),
              width: 40,
              height: 40,
              alignment: Alignment.center,
              child: Transform.rotate(
                angle: (bearing - 45) * math.pi / 180,
                child: Icon(
                  Icons.flight,
                  color: Colors.orange.shade600,
                  size: 32,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
