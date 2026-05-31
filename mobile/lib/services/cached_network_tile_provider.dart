import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';

import 'map_tile_cache.dart';

/// Network tile provider with disk cache, retries, and multi-URL fallback.
///
/// Does not cancel in-flight downloads when panning (better on mobile than
/// [CancellableNetworkTileProvider], which leaves transparent holes).
class CachedNetworkTileProvider extends TileProvider {
  CachedNetworkTileProvider({
    required this.urlTemplates,
    Map<String, String>? headers,
    Dio? dioClient,
  })  : _dio = dioClient ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 20),
                headers: headers ?? const {},
              ),
            ),
        super(headers: headers);

  final List<String> urlTemplates;
  final Dio _dio;

  @override
  bool get supportsCancelLoading => false;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    final urls = [
      for (final template in urlTemplates)
        populateTemplatePlaceholders(template, coordinates, options),
    ];
    return _CachedTileImageProvider(
      cacheKey: '${coordinates.z}_${coordinates.x}_${coordinates.y}',
      urls: urls,
      headers: headers,
      dio: _dio,
    );
  }

  @override
  void dispose() {
    _dio.close();
    super.dispose();
  }
}

class _CachedTileImageProvider extends ImageProvider<_CachedTileImageProvider> {
  const _CachedTileImageProvider({
    required this.cacheKey,
    required this.urls,
    required this.headers,
    required this.dio,
  });

  final String cacheKey;
  final List<String> urls;
  final Map<String, String> headers;
  final Dio dio;

  static final _placeholder = Uint8List.fromList([
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x08, 0x00, 0x00, 0x00, 0x08, 0x08, 0x02, 0x00, 0x00, 0x00, 0x4B, 0x6D, 0x29,
    0xDE, 0x00, 0x00, 0x00, 0x1C, 0x49, 0x44, 0x41, 0x54, 0x08, 0xD7, 0x63, 0xF8, 0xCF, 0xC0, 0xC0,
    0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0, 0xC0,
    0xC0, 0x00, 0x00, 0x6D, 0x0D, 0x2A, 0xE4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
    0x42, 0x60, 0x82,
  ]);

  @override
  ImageStreamCompleter loadImage(
    _CachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) =>
      MultiFrameImageStreamCompleter(
        codec: _load(key, decode),
        scale: 1,
        debugLabel: key.urls.first,
      );

  Future<Codec> _load(
    _CachedTileImageProvider key,
    ImageDecoderCallback decode,
  ) async {
    final cached = await MapTileCache.instance.read(key.cacheKey);
    if (cached != null) {
      return decode(await ImmutableBuffer.fromUint8List(Uint8List.fromList(cached)));
    }

    for (final url in key.urls) {
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          final res = await key.dio.getUri<Uint8List>(
            Uri.parse(url),
            options: Options(
              headers: key.headers,
              responseType: ResponseType.bytes,
            ),
          );
          final data = res.data;
          if (data != null && data.length >= 128) {
            unawaited(MapTileCache.instance.write(key.cacheKey, data));
            return decode(await ImmutableBuffer.fromUint8List(data));
          }
        } catch (_) {
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 350));
          }
        }
      }
    }

    return decode(await ImmutableBuffer.fromUint8List(_placeholder));
  }

  @override
  Future<_CachedTileImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  bool operator ==(Object other) =>
      other is _CachedTileImageProvider && cacheKey == other.cacheKey;

  @override
  int get hashCode => cacheKey.hashCode;
}
