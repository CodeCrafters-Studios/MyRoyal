import 'dart:async';
import 'dart:io';

import 'package:MyRoyal/base/services/version_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:dio_request_inspector/dio_request_inspector.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:MyRoyal/base/config/app_config.dart';
import 'package:MyRoyal/app/modules/attendance/widget/attendance_widget_bootstrap.dart';
import 'package:MyRoyal/base/config/app_constants.dart';
import 'package:MyRoyal/base/config/environment_config.dart';
import 'package:MyRoyal/base/data/app_encryption.dart';
import 'package:MyRoyal/base/festive/app_icon_switcher.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_event_service.dart';
import 'package:MyRoyal/base/initialization/firebase_remote_config.dart';
import 'package:MyRoyal/base/initialization/start_route.dart';
import 'package:MyRoyal/app/shared/services/in_app_review_service.dart';
import 'package:MyRoyal/base/services/http_service.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';
import 'package:MyRoyal/base/utils/biometrics.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/base/utils/get_device_info.dart';
import 'package:MyRoyal/base/utils/initial_route.dart';
import 'package:MyRoyal/base/utils/location/app_location.dart';
import 'package:MyRoyal/base/utils/network/network_info.dart';
import 'package:MyRoyal/base/utils/permission/app_permission.dart';
import 'package:MyRoyal/base/utils/share/app_share.dart';
import 'package:MyRoyal/base/utils/storage/app_storage.dart';
import 'package:MyRoyal/base/utils/token/app_token.dart';
import 'package:MyRoyal/firebase_options.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:local_auth/local_auth.dart';
import 'package:media_store_plus/media_store_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// This is the main entry point of the app which performs any setups before
/// running the app.
Future<void> setupAndRunApp(
  Widget Function(EnvironmentConfig) appBuilder, {
  required EnvironmentConfig environment,
}) async {
  // enableFlutterDriverExtension();
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  if (Platform.isAndroid) {
    await MediaStore.ensureInitialized();
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  // Configure global app tools before launching the app
  await configureApp(environment);

  // Pick the first screen now, while Android's launch screen (with the
  // possibly festive app icon) is still showing: no second splash.
  await _prepareStart(environment);

  // Build the widget
  final appWidget = appBuilder(environment);

  // Finally run the widget
  FirebaseMessaging.onBackgroundMessage(remoteMessageHandler);
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterError;

  await FlutterDownloader.initialize(
    debug: environment.environment == EnvironmentType.production ? false : true,
    ignoreSsl: true,
  );

  await initializeDateFormatting('id_ID', null).then(
    (_) => runApp(
      environment.environment == EnvironmentType.production
          ? appWidget
          : DioRequestInspectorMain(
              inspector: DioRequestInspector(isInspectorEnabled: true),
              child: appWidget,
            ),
    ),
  );

  // Home screen attendance widget: launch taps + shared storage (EPIC 02).
  unawaited(startAttendanceWidget());
}

Future<void> _prepareStart(EnvironmentConfig environment) async {
  try {
    final appStorage = Get.find<AppStorage>();
    // Drives the in-app review prompt; counted once per cold start.
    await InAppReviewService().incrementUsageCount(appStorage);
    final device = await Get.find<DeviceInfo>().info();
    StartRoute.value = chooseStartRoute(
      isProduction: environment.environment == EnvironmentType.production,
      isPhysicalDevice: device.isPhysicalDevice,
      savedRoute: await Get.find<InitialRouteImpl>().route,
    );
  } catch (e) {
    // Welcome screen re-checks the route itself, so this is only slower.
    AppUtils.logApp('START ROUTE FAILED, falling back to splash: $e');
  }
}

Future<void> remoteMessageHandler(RemoteMessage message) async {
  AppUtils.logApp('REMOTE MESSAGE HANDLER');
  AppUtils.logApp('${message.data}');
}

/// Configures application tools and packages before running the app. Services
/// such as Firebase or background handlers can be configured here.
Future configureApp(EnvironmentConfig envConfig) async {
  await Firebase.initializeApp(
    name: envConfig.environment == EnvironmentType.production
        ? "MyRoyal"
        : "MyRoyal-Dev",
    options: DefaultFirebaseOptions.currentPlatform,
  );
  unawaited(MellotippetFirebaseRemoteConfig.initialize());
  await Hive.initFlutter();
  final box = await Hive.openBox(IROYAL_STORAGE);
  unawaited(_setupNotifications(box));
  AppConfig.environment = envConfig;

  final deviceInfoPlugin = DeviceInfoPlugin();
  final packageInfo = await PackageInfo.fromPlatform();
  final auth = LocalAuthentication();
  final dio = Dio();
  final inspector = DioRequestInspector(isInspectorEnabled: true);
  final internetConnectionChecker = InternetConnectionChecker.createInstance();
  final appDialogImpl = AppDialogImpl();
  final Connectivity connectivity = Connectivity();
  final firebaseRemoteConfig = MellotippetFirebaseRemoteConfig();

  Get
    ..put(AppConfig.environment)
    ..put(dio)
    ..put(box)
    ..put(inspector)
    ..put(AppStorage(box: box))
    ..put(
      DeviceInfo(
        deviceInfoPlugin: deviceInfoPlugin,
        packageInfo: packageInfo,
      ),
    )
    ..put(NetworkInfoImpl(internetConnectionChecker))
    ..put(AppLocationImpl())
    ..put(appDialogImpl)
    ..put(AppPermissionImpl())
    ..put(AppShareImpl())
    ..put(AuthBiometricsImpl(
        auth: auth, appDialog: appDialogImpl, appStorage: Get.find()))
    ..put(InitialRouteImpl(appStorage: Get.find()))
    ..put(AppEncryptImpl())
    ..put(
      HttpService(
        dio: Get.find(),
        inspector: Get.find(),
        appStorage: Get.find(),
        networkInfo: Get.find<NetworkInfoImpl>(),
        connectivity: connectivity,
        deviceInfo: DeviceInfo(
          deviceInfoPlugin: deviceInfoPlugin,
          packageInfo: packageInfo,
        ),
      ),
    )
    ..put(
      AppTokenImpl(
        appStorage: Get.find(),
        http: Get.find(),
      ),
    )
    ..put(connectivity)
    ..put(firebaseRemoteConfig)
    ..put<VersionService>(
      VersionService(
        firebaseRemoteConfig: Get.find<MellotippetFirebaseRemoteConfig>(),
        deviceInfo: DeviceInfo(
          deviceInfoPlugin: deviceInfoPlugin,
          packageInfo: packageInfo,
        ),
        appDialog: appDialogImpl,
      ),
      permanent: true,
    );
  // ..put(CommonParamsImpl(appToken: Get.find<AppTokenImpl>()));

  Get.put(
    FestiveEventService(
      readRaw: () => firebaseRemoteConfig.getFestiveEventsRaw(
        isDev: envConfig.environment == EnvironmentType.development,
      ),
      configUpdates: MellotippetFirebaseRemoteConfig.activated,
      now: DateTime.now,
      iconSwitcher: Platform.isAndroid
          ? MethodChannelAppIconSwitcher()
          : NoopAppIconSwitcher(),
      assetCache: DefaultFestiveAssetCache(),
      manufacturer: Platform.isAndroid
          ? (await deviceInfoPlugin.androidInfo).manufacturer
          : '',
    ),
    permanent: true,
  );
}

/// Configures Firebase notifications
Future<void> _setupNotifications(Box box) async {
  AppStorage appStorage = AppStorage(box: box);

  try {
    await FirebaseMessaging.instance.requestPermission();
    await FirebaseMessaging.instance.getToken().then((token) async {
      if (token != null) {
        String fcmToken = token.toString();
        await appStorage.write(CACHE_FCM_TOKEN, fcmToken);
        AppUtils.logApp('[FIREBASE] FCM TOKEN :::: $fcmToken');
      }
    });

    if (!kIsWeb) {
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  } catch (e) {
    AppUtils.logApp('[FIREBASE] Error setting up notifications: $e');
  }
}
