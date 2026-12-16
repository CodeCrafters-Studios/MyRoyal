import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/widgets/festive_splash_background.dart';

class MapAssetCache implements FestiveAssetCache {
  MapAssetCache(this.files);
  final Map<String, File> files;
  final asked = <String>[];
  @override
  Future<void> precache(List<String> urls) async =>
      throw StateError('splash must not download');
  @override
  Future<File?> cachedFile(String url) async {
    asked.add(url);
    return files[url];
  }
}

FestiveEvent eventWithSplash(String? url) => FestiveEvent(
      id: 'imlek_2027',
      start: DateTime(2027, 2, 6),
      end: DateTime(2027, 2, 8),
      theme: FestiveTheme(splashImageUrl: url),
    );

void main() {
  group('festiveSplashFile', () {
    test('cache hit returns the file', () async {
      final file = File('/tmp/imlek_splash.webp');
      final cache = MapAssetCache({'https://cdn.example/s.webp': file});
      expect(
          await festiveSplashFile(
              eventWithSplash('https://cdn.example/s.webp'), cache),
          file);
    });

    test('cache miss returns null without downloading', () async {
      final cache = MapAssetCache({});
      expect(
          await festiveSplashFile(
              eventWithSplash('https://cdn.example/s.webp'), cache),
          isNull);
      expect(cache.asked, ['https://cdn.example/s.webp']);
    });

    test('no event or no splash url returns null', () async {
      final cache = MapAssetCache({});
      expect(await festiveSplashFile(null, cache), isNull);
      expect(await festiveSplashFile(eventWithSplash(null), cache), isNull);
      expect(cache.asked, isEmpty);
    });
  });

  group('FestiveSplashBackground', () {
    testWidgets('cached splash file replaces background asset', (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: FestiveSplashBackground(file: File('/tmp/imlek_splash.webp'))));
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<FileImage>());
    });

    testWidgets('cache miss keeps default background', (tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: FestiveSplashBackground(file: null)));
      final image = tester.widget<Image>(find.byType(Image));
      expect(image.image, isA<AssetImage>());
      expect((image.image as AssetImage).assetName,
          'assets/images/img_bg_page.png');
    });
  });
}
