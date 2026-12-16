import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_disposable.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';

class MellotippetFirebaseRemoteConfig extends GetxService {
  final remoteConfig = FirebaseRemoteConfig.instance;

  static final StreamController<void> _activated =
      StreamController<void>.broadcast();

  /// Emits after fresh values are activated: once after the startup fetch,
  /// then after every realtime update.
  static Stream<void> get activated => _activated.stream;

  static Future<void> initialize() async {
    final remoteConfig = FirebaseRemoteConfig.instance;

    try {
      await remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: const Duration(hours: 1),
        ),
      );

      final bool activated = await remoteConfig.fetchAndActivate();
      AppUtils.logApp('REMOTE CONFIG ACTIVATED: $activated');
      _activated.add(null);
    } catch (e) {
      // Silently fail on simulator — remote config is non-critical
      AppUtils.logApp('REMOTE CONFIG ERROR (safe to ignore on simulator): $e');
    }

    remoteConfig.onConfigUpdated.listen((event) async {
      await remoteConfig.activate();
      _activated.add(null);
    });
  }

  // Helper methods to simplify using the values in other parts of the code
  String getRequiredMinimumVersion() =>
      remoteConfig.getString('requiredMinimumVersion');

  String getRecommendedMinimumVersion() =>
      remoteConfig.getString('recommendedMinimumVersion');

  bool getForceUpdateVersion() => remoteConfig.getBool('forceUpdateVersion');

  /// The holiday schedule key; dev builds use their own so testers can try
  /// an event without it going live in prod (both share one Firebase project).
  static String festiveEventsKey({required bool isDev}) =>
      isDev ? 'festive_events_dev' : 'festive_events';

  String getFestiveEventsRaw({required bool isDev}) =>
      remoteConfig.getString(festiveEventsKey(isDev: isDev));
  bool newUpdate() => remoteConfig.getBool('newUpdate');
}
