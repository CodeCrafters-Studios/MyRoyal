import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/initialization/start_route.dart';

void main() {
  group('chooseStartRoute', () {
    test('returning logged-in user goes straight to Home', () {
      expect(
        chooseStartRoute(
          isProduction: true,
          isPhysicalDevice: true,
          savedRoute: Routes.BOTTOMNAVBAR,
        ),
        Routes.BOTTOMNAVBAR,
      );
    });

    test('logged-out user goes straight to Login', () {
      expect(
        chooseStartRoute(
          isProduction: true,
          isPhysicalDevice: true,
          savedRoute: Routes.LOGIN,
        ),
        Routes.LOGIN,
      );
    });

    test('first run goes to the Welcome screen', () {
      expect(
        chooseStartRoute(
          isProduction: true,
          isPhysicalDevice: true,
          savedRoute: Routes.SPLASH,
        ),
        Routes.SPLASH,
      );
    });

    test('production on an emulator goes to Welcome for the block dialog', () {
      expect(
        chooseStartRoute(
          isProduction: true,
          isPhysicalDevice: false,
          savedRoute: Routes.BOTTOMNAVBAR,
        ),
        Routes.SPLASH,
      );
    });

    test('dev builds on an emulator skip the block', () {
      expect(
        chooseStartRoute(
          isProduction: false,
          isPhysicalDevice: false,
          savedRoute: Routes.BOTTOMNAVBAR,
        ),
        Routes.BOTTOMNAVBAR,
      );
    });
  });
}
