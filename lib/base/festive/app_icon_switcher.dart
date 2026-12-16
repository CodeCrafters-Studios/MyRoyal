import 'package:flutter/services.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';

/// Tells the platform which launcher icon it should show. The platform
/// decides when to apply it (Android: when the app goes to the background).
abstract class AppIconSwitcher {
  Future<void> setDesiredIcon(String key);

  /// Whether the screen the user is on can be left without losing anything.
  /// The platform only switches the icon when the app is left from such a
  /// screen, because the switch restarts the app from splash next time.
  Future<void> setSwitchAllowed(bool allowed);
}

/// Android: `MainActivity` stores the wanted icon and applies it in onStop.
class MethodChannelAppIconSwitcher implements AppIconSwitcher {
  static const _channel = MethodChannel('myroyal/app_icon');

  @override
  Future<void> setDesiredIcon(String key) =>
      _invoke('setDesiredIcon', {'key': key});

  @override
  Future<void> setSwitchAllowed(bool allowed) =>
      _invoke('setSwitchAllowed', {'allowed': allowed});

  Future<void> _invoke(String method, Map<String, Object> args) async {
    try {
      await _channel.invokeMethod<void>(method, args);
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

  @override
  Future<void> setSwitchAllowed(bool allowed) async {}
}
