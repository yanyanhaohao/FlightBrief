import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../services/cached_network_tile_provider.dart';

/// Shared basemap: disk cache, retries, multi-source fallback, mobile-tuned buffers.
class SigmetBasemapLayer extends StatefulWidget {
  const SigmetBasemapLayer({super.key});

  @override
  State<SigmetBasemapLayer> createState() => _SigmetBasemapLayerState();
}

class _SigmetBasemapLayerState extends State<SigmetBasemapLayer> {
  late final CachedNetworkTileProvider _tileProvider;

  /// Tried in order until one succeeds; successful tiles are cached locally.
  static const _urlTemplates = [
    'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
    'https://tile.openstreetmap.de/{z}/{x}/{y}.png',
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  ];

  static const _subdomains = ['a', 'b', 'c', 'd'];
  static const _userAgent = 'com.tafmetar.taf_metar_mobile';

  @override
  void initState() {
    super.initState();
    _tileProvider = CachedNetworkTileProvider(urlTemplates: _urlTemplates);
  }

  @override
  void dispose() {
    _tileProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: _urlTemplates.first,
      subdomains: _subdomains,
      userAgentPackageName: _userAgent,
      tileProvider: _tileProvider,
      // Standard tiles load faster and cache smaller than @2x retina.
      retinaMode: false,
      maxNativeZoom: 18,
      keepBuffer: 12,
      panBuffer: 4,
      tileDisplay: const TileDisplay.instantaneous(),
    );
  }
}
