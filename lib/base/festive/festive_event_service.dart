import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:MyRoyal/app/routes/app_pages.dart';
import 'package:MyRoyal/base/festive/app_icon_switcher.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/festive_resolver.dart';
import 'package:MyRoyal/base/utils/app_utils.dart';

/// Screens the app can be left from without losing anything when the icon
/// switch restarts it: Home (tab 0 of the bottom bar) with no dialog or sheet
/// on top, and the entry screens.
bool isSafeScreenForIconSwitch({
  required String route,
  required int tabIndex,
  required bool overlayOpen,
}) {
  if (overlayOpen) return false;
  if (route == Routes.SPLASH ||
      route == Routes.LOGIN ||
      route == Routes.ONBOARDING) {
    return true;
  }
  return (route == Routes.BOTTOMNAVBAR || route == Routes.HOME) &&
      tabIndex == 0;
}

/// Publishes today's holiday from Remote Config and keeps the launcher icon
/// and theme assets in step with it.
class FestiveEventService extends GetxService with WidgetsBindingObserver {
  FestiveEventService({
    required String Function() readRaw,
    required Stream<void> configUpdates,
    required DateTime Function() now,
    required AppIconSwitcher iconSwitcher,
    required FestiveAssetCache assetCache,
    required String manufacturer,
  })  : _readRaw = readRaw,
        _configUpdates = configUpdates,
        _now = now,
        _iconSwitcher = iconSwitcher,
        _assetCache = assetCache,
        _manufacturer = manufacturer;

  final String Function() _readRaw;
  final Stream<void> _configUpdates;
  final DateTime Function() _now;
  final AppIconSwitcher _iconSwitcher;
  final FestiveAssetCache _assetCache;
  final String _manufacturer;

  /// The holiday in effect today, or `null` for the normal look.
  final activeEvent = Rxn<FestiveEvent>();

  FestiveConfig? _config;
  bool? _sentSwitchAllowed;
  DateTime? _resolvedDay;
  String? _sentIconKey;
  StreamSubscription<void>? _updates;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _updates = _configUpdates.listen((_) => refresh());
    refresh();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _updates?.cancel();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onAppResumed();
  }

  /// Re-reads Remote Config and re-resolves today's holiday.
  Future<void> refresh() async {
    _config = FestiveConfig.tryParse(_readRaw());
    await _resolve();
  }

  /// Re-resolves only when the calendar day changed since the last resolve.
  Future<void> onAppResumed() async {
    if (_dateOnly(_now()) == _resolvedDay) return;
    await _resolve();
  }

  /// Tells the platform whether the current screen is safe to switch the
  /// icon from. Sends only when the answer changes.
  Future<void> onScreenChanged({
    required String route,
    required int tabIndex,
    required bool overlayOpen,
  }) async {
    final allowed = isSafeScreenForIconSwitch(
      route: route,
      tabIndex: tabIndex,
      overlayOpen: overlayOpen,
    );
    if (allowed == _sentSwitchAllowed) return;
    _sentSwitchAllowed = allowed;
    await _iconSwitcher.setSwitchAllowed(allowed);
  }

  /// Reads the current route and overlay state from GetX and reports it,
  /// with the bottom bar's [tabIndex]. Call after any route or tab change.
  static void reportCurrentScreen({required int tabIndex}) {
    if (!Get.isRegistered<FestiveEventService>()) return;
    Get.find<FestiveEventService>().onScreenChanged(
      route: Get.currentRoute,
      tabIndex: tabIndex,
      overlayOpen:
          (Get.isDialogOpen ?? false) || (Get.isBottomSheetOpen ?? false),
    );
  }

  Future<void> _resolve() async {
    final now = _now();
    _resolvedDay = _dateOnly(now);
    final event = resolveActiveEvent(_config, now);
    activeEvent.value = event;

    final iconKey = resolveIconKey(_config, event, _manufacturer);
    if (iconKey != _sentIconKey) {
      _sentIconKey = iconKey;
      await _iconSwitcher.setDesiredIcon(iconKey);
    }

    final urls = [
      for (final e in eventsToPrecache(_config, now)) ...?e.theme?.assetUrls,
    ];
    if (urls.isEmpty) return;
    try {
      await _assetCache.precache(urls);
    } catch (e) {
      AppUtils.logApp('FESTIVE PRECACHE FAILED: $e');
    }
  }

  static DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);
}
