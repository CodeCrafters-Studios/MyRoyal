import 'package:MyRoyal/app/routes/app_pages.dart';

/// The first screen to draw. Decided before `runApp`, while Android's launch
/// screen (which shows the — possibly festive — app icon) is still up, so
/// there is no second, Flutter-drawn splash.
///
/// [savedRoute] comes from `InitialRouteImpl.route`: SPLASH (the first-run
/// Welcome screen), LOGIN or BOTTOMNAVBAR. Production builds on an emulator
/// always open Welcome, which shows the blocking dialog.
String chooseStartRoute({
  required bool isProduction,
  required bool isPhysicalDevice,
  required String savedRoute,
}) {
  if (isProduction && !isPhysicalDevice) return Routes.SPLASH;
  return savedRoute;
}

/// Set by `setupAndRunApp`; read by `GetMaterialApp.initialRoute`.
class StartRoute {
  StartRoute._();

  static String value = Routes.SPLASH;
}
