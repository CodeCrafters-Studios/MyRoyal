import 'dart:async';
import 'dart:io';

import 'package:MyRoyal/base/config/app_config.dart';
import 'package:MyRoyal/base/config/environment_config.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_event_service.dart';
import 'package:MyRoyal/base/festive/widgets/festive_splash_background.dart'
    as festive_splash;
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/utils/get_device_info.dart';
import 'package:MyRoyal/base/utils/initial_route.dart';
import 'package:MyRoyal/base/utils/storage/app_storage.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';

class SplashController extends GetxController {
  SplashController({
    required this.appStorage,
    required this.deviceInfo,
    this.festiveEvents,
    this.festiveAssets,
  });

  final AppStorage appStorage;
  final DeviceInfo deviceInfo;
  final FestiveEventService? festiveEvents;
  final FestiveAssetCache? festiveAssets;

  /// Holiday splash background, set only when it is already downloaded.
  final Rxn<File> festiveSplashFile = Rxn<File>();

  @override
  onInit() {
    unawaited(_loadFestiveSplash());
    _initData();
    super.onInit();
  }

  Future<void> _initData() async {
    if (AppConfig.environment.environment == EnvironmentType.production) {
      final info = await deviceInfo.info();
      if (!info.isPhysicalDevice) {
        AppDialogImpl().showErrorDialog(
          title: "Emulator Terdeteksi",
          description:
              "Aplikasi ini tidak dapat dijalankan di emulator atau perangkat virtual demi alasan keamanan.",
          textButton: "Tutup Aplikasi",
          onPress: () {
            if (Platform.isAndroid) {
              SystemNavigator.pop();
            } else {
              exit(0);
            }
          },
        );
        return;
      }
    }

    // Normally startup already opened the right screen (see StartRoute), so
    // this only matters as a fallback: anyone but a first-run user moves on.
    await checkRoutes();
  }

  Future<void> _loadFestiveSplash() async {
    final events = festiveEvents;
    final assets = festiveAssets;
    if (events == null || assets == null) return;
    festiveSplashFile.value = await festive_splash.festiveSplashFile(
        events.activeEvent.value, assets);
  }

  Future<void> checkRoutes() async {
    final route = await Get.find<InitialRouteImpl>().route;
    if (route != Routes.SPLASH) {
      unawaited(Get.offNamed(route));
    }
  }

  void goToOnBoarding() {
    Get.offAllNamed(Routes.ONBOARDING);
  }
}
