import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';

class FakeFileInfo implements FileInfo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCacheManager implements BaseCacheManager {
  FakeCacheManager({this.failing = const {}});
  final Set<String> failing;
  final downloaded = <String>[];

  @override
  Future<FileInfo> downloadFile(String url,
      {String? key,
      Map<String, String>? authHeaders,
      bool force = false}) async {
    if (failing.contains(url)) throw const HttpExceptionWithStatus(404, 'nope');
    downloaded.add(url);
    return FakeFileInfo();
  }

  @override
  Future<FileInfo?> getFileFromCache(String key,
          {bool ignoreMemCache = false}) async =>
      null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('one failed download does not stop the others', () async {
    final manager =
        FakeCacheManager(failing: {'https://cdn.example/header.webp'});
    final cache = DefaultFestiveAssetCache(manager);
    await cache.precache([
      'https://cdn.example/header.webp',
      'https://cdn.example/splash.webp',
      'https://cdn.example/greeting.webp',
    ]);
    expect(manager.downloaded, [
      'https://cdn.example/splash.webp',
      'https://cdn.example/greeting.webp',
    ]);
  });
}
