import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/base/festive/app_icon_switcher.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_event_service.dart';
import 'package:MyRoyal/base/initialization/firebase_remote_config.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';

class FakeIconSwitcher implements AppIconSwitcher {
  final keys = <String>[];
  final allowed = <bool>[];
  @override
  Future<void> setDesiredIcon(String key) async => keys.add(key);
  @override
  Future<void> setSwitchAllowed(bool value) async => allowed.add(value);
}

class FakeAssetCache implements FestiveAssetCache {
  FakeAssetCache({this.fail = false});
  final bool fail;
  final precached = <String>[];
  @override
  Future<void> precache(List<String> urls) async {
    if (fail) throw const SocketException('offline');
    precached.addAll(urls);
  }

  @override
  Future<File?> cachedFile(String url) async => null;
}

String raw(List<Map<String, dynamic>> events) =>
    jsonEncode({'version': 1, 'events': events});

final imlekJson = {
  'id': 'imlek_2027',
  'icon': 'imlek',
  'start': '2027-02-06',
  'end': '2027-02-08',
  'theme': {
    'headerImageUrl': 'https://cdn.example/imlek_header.webp',
    'splashImageUrl': 'https://cdn.example/imlek_splash.webp',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeIconSwitcher switcher;
  late FakeAssetCache cache;
  late StreamController<void> updates;
  late DateTime now;
  late String config;

  FestiveEventService build({FakeAssetCache? assetCache}) =>
      FestiveEventService(
        readRaw: () => config,
        configUpdates: updates.stream,
        now: () => now,
        iconSwitcher: switcher,
        assetCache: assetCache ?? cache,
        manufacturer: 'samsung',
      );

  setUp(() {
    switcher = FakeIconSwitcher();
    cache = FakeAssetCache();
    updates = StreamController<void>.broadcast();
    now = DateTime(2027, 2, 6, 9);
    config = raw([imlekJson]);
  });

  tearDown(() async {
    await updates.close();
    Get.reset();
  });

  test('refresh publishes active event and sends icon key', () async {
    final service = build();
    await service.refresh();
    expect(service.activeEvent.value!.id, 'imlek_2027');
    expect(switcher.keys, ['imlek']);
  });

  test('refresh with no event sends default', () async {
    now = DateTime(2027, 3, 1);
    final service = build();
    await service.refresh();
    expect(service.activeEvent.value, isNull);
    expect(switcher.keys, ['default']);
  });

  test('refresh with malformed config sends default', () async {
    config = '{oops';
    final service = build();
    await service.refresh();
    expect(service.activeEvent.value, isNull);
    expect(switcher.keys, ['default']);
  });

  test('config update triggers refresh', () async {
    now = DateTime(2027, 3, 1);
    final service = Get.put(build());
    await pumpEventQueue();
    expect(switcher.keys, ['default']);

    config = jsonEncode({
      'version': 1,
      'override': 'imlek_2027',
      'events': [imlekJson],
    });
    updates.add(null);
    await pumpEventQueue();
    expect(service.activeEvent.value!.id, 'imlek_2027');
    expect(switcher.keys.last, 'imlek');
  });

  test('onAppResumed re-resolves when the calendar day changed', () async {
    now = DateTime(2027, 2, 5, 22);
    final service = build();
    await service.refresh();
    expect(service.activeEvent.value, isNull);

    now = DateTime(2027, 2, 6, 7);
    await service.onAppResumed();
    expect(service.activeEvent.value!.id, 'imlek_2027');
    expect(switcher.keys, ['default', 'imlek']);
  });

  test('onAppResumed same day does not call switcher again', () async {
    final service = build();
    await service.refresh();
    now = DateTime(2027, 2, 6, 23, 59);
    await service.onAppResumed();
    expect(switcher.keys, ['imlek']);
  });

  test('refresh precaches assetUrls of eventsToPrecache', () async {
    now = DateTime(2027, 2, 3);
    final service = build();
    await service.refresh();
    expect(service.activeEvent.value, isNull);
    expect(cache.precached, [
      'https://cdn.example/imlek_header.webp',
      'https://cdn.example/imlek_splash.webp',
    ]);
  });

  test('precache failure does not throw', () async {
    final service = build(assetCache: FakeAssetCache(fail: true));
    await expectLater(service.refresh(), completes);
    expect(service.activeEvent.value!.id, 'imlek_2027');
  });

  group('MethodChannelAppIconSwitcher', () {
    const channel = MethodChannel('myroyal/app_icon');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('sends setDesiredIcon with the key', () async {
      MethodCall? received;
      messenger.setMockMethodCallHandler(channel, (call) async {
        received = call;
        return null;
      });
      await MethodChannelAppIconSwitcher().setDesiredIcon('imlek');
      expect(received!.method, 'setDesiredIcon');
      expect(received!.arguments, {'key': 'imlek'});
    });

    test('swallows platform errors', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'boom');
      });
      await expectLater(
          MethodChannelAppIconSwitcher().setDesiredIcon('imlek'), completes);
    });

    test('missing native handler is not an error', () async {
      await expectLater(
          MethodChannelAppIconSwitcher().setDesiredIcon('imlek'), completes);
    });
  });

  test('dev builds read festive_events_dev, others festive_events', () {
    expect(MellotippetFirebaseRemoteConfig.festiveEventsKey(isDev: true),
        'festive_events_dev');
    expect(MellotippetFirebaseRemoteConfig.festiveEventsKey(isDev: false),
        'festive_events');
  });

  group('isSafeScreenForIconSwitch', () {
    test('Home tab with nothing on top is safe', () {
      expect(
          isSafeScreenForIconSwitch(
              route: Routes.BOTTOMNAVBAR, tabIndex: 0, overlayOpen: false),
          isTrue);
    });

    test('other tabs are not safe', () {
      expect(
          isSafeScreenForIconSwitch(
              route: Routes.BOTTOMNAVBAR, tabIndex: 1, overlayOpen: false),
          isFalse);
    });

    test('a dialog or sheet over Home is not safe', () {
      expect(
          isSafeScreenForIconSwitch(
              route: Routes.BOTTOMNAVBAR, tabIndex: 0, overlayOpen: true),
          isFalse);
    });

    test('splash, login and onboarding are safe', () {
      for (final route in [Routes.SPLASH, Routes.LOGIN, Routes.ONBOARDING]) {
        expect(
            isSafeScreenForIconSwitch(
                route: route, tabIndex: 3, overlayOpen: false),
            isTrue,
            reason: route);
      }
    });

    test('any pushed feature screen is not safe', () {
      expect(
          isSafeScreenForIconSwitch(
              route: Routes.NOTIFICATIONS, tabIndex: 0, overlayOpen: false),
          isFalse);
    });
  });

  group('onScreenChanged', () {
    test('sends the safety flag', () async {
      final service = build();
      await service.onScreenChanged(
          route: Routes.BOTTOMNAVBAR, tabIndex: 0, overlayOpen: false);
      await service.onScreenChanged(
          route: Routes.NOTIFICATIONS, tabIndex: 0, overlayOpen: false);
      expect(switcher.allowed, [true, false]);
    });

    test('only sends when the flag changes', () async {
      final service = build();
      await service.onScreenChanged(
          route: Routes.SPLASH, tabIndex: 0, overlayOpen: false);
      await service.onScreenChanged(
          route: Routes.BOTTOMNAVBAR, tabIndex: 0, overlayOpen: false);
      await service.onScreenChanged(
          route: Routes.NOTIFICATIONS, tabIndex: 0, overlayOpen: false);
      await service.onScreenChanged(
          route: Routes.BOTTOMNAVBAR, tabIndex: 2, overlayOpen: false);
      expect(switcher.allowed, [true, false]);
    });
  });

  test('MethodChannelAppIconSwitcher sends setSwitchAllowed', () async {
    const channel = MethodChannel('myroyal/app_icon');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return null;
    });
    await MethodChannelAppIconSwitcher().setSwitchAllowed(true);
    messenger.setMockMethodCallHandler(channel, null);
    expect(received!.method, 'setSwitchAllowed');
    expect(received!.arguments, {'allowed': true});
  });
}
