import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';

/// Holiday images and animations on disk. Shares `DefaultCacheManager` with
/// `CachedNetworkImage`, so a pre-cached header image loads without network.
abstract class FestiveAssetCache {
  /// Downloads [urls] into the cache. A URL that fails is skipped, so one
  /// broken asset never blocks the others.
  Future<void> precache(List<String> urls);

  /// The cached file for [url], or `null` if it isn't downloaded yet.
  /// Never touches the network.
  Future<File?> cachedFile(String url);
}

class DefaultFestiveAssetCache implements FestiveAssetCache {
  DefaultFestiveAssetCache([BaseCacheManager? cacheManager])
      : _cacheManager = cacheManager ?? DefaultCacheManager();

  final BaseCacheManager _cacheManager;

  @override
  Future<void> precache(List<String> urls) async {
    for (final url in urls) {
      if (await cachedFile(url) != null) continue;
      try {
        await _cacheManager.downloadFile(url);
      } catch (e) {
        AppUtils.logApp('FESTIVE ASSET DOWNLOAD FAILED: $url $e');
      }
    }
  }

  @override
  Future<File?> cachedFile(String url) async {
    try {
      final info = await _cacheManager.getFileFromCache(url);
      return info?.file;
    } catch (_) {
      return null;
    }
  }
}
