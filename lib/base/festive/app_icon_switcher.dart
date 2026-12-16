import 'package:flutter/services.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';

/// Tells the platform which launcher icon it should show. The platform
/// decides when to apply it (Android: when the app goes to the background).
abstract class AppIconSwitcher {
  Future<void> setDesiredIcon(String key);
}

/// Android: `MainActivity` stores the wanted icon and applies it in onStop.
class MethodChannelAppIconSwitcher implements AppIconSwitcher {
  static const _channel = MethodChannel('myroyal/app_icon');

  @override
  Future<void> setDesiredIcon(String key) async {
    try {
      await _channel.invokeMethod<void>('setDesiredIcon', {'key': key});
    } on PlatformException catch (e) {
      AppUtils.logApp('APP ICON SWITCH FAILED: ${e.code} ${e.message}');
    } on MissingPluginException {
      AppUtils.logApp('APP ICON SWITCH UNAVAILABLE');
    }
  }
}

/// iOS and other platforms: icon switching is not supported yet.
class NoopAppIconSwitcher implements AppIconSwitcher {
  @override
  Future<void> setDesiredIcon(String key) async {}
}
