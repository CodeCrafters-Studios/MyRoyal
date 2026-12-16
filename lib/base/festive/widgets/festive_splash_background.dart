import 'dart:io';

import 'package:flutter/material.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';

const _defaultSplashBackground = 'assets/images/img_bg_page.png';

/// The holiday splash image, only if it is already on disk. Never downloads:
/// splash must not wait on the network.
Future<File?> festiveSplashFile(
  FestiveEvent? event,
  FestiveAssetCache cache,
) async {
  final url = event?.theme?.splashImageUrl;
  if (url == null) return null;
  return cache.cachedFile(url);
}

/// Splash background: the cached holiday [file] when there is one, otherwise
/// the normal background. Falls back if the file can't be decoded.
class FestiveSplashBackground extends StatelessWidget {
  const FestiveSplashBackground({super.key, required this.file});

  final File? file;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final fallback = Image.asset(
      _defaultSplashBackground,
      height: size.height,
      fit: BoxFit.cover,
    );
    final festive = file;
    if (festive == null) return fallback;
    return Image.file(
      festive,
      height: size.height,
      width: size.width,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
