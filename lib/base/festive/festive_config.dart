import 'dart:convert';
import 'dart:ui';

import 'package:MyRoyal/base/utils/app_utils.dart';

/// Launcher icons bundled in the app. These keys are permanent once shipped:
/// each one maps to an Android `activity-alias` (see AppIconController.kt).
class FestiveIconKey {
  FestiveIconKey._();

  static const fallback = 'default';
  static const all = [
    'default',
    'tahun_baru',
    'imlek',
    'lebaran',
    'hut_ri',
    'natal',
  ];
}

/// Server-supplied holiday dressing. Every field is optional; each surface
/// falls back to its normal look on its own.
class FestiveTheme {
  const FestiveTheme({
    this.headerImageUrl,
    this.headerLottieUrl,
    this.splashImageUrl,
    this.accentColor,
    this.greetingImageUrl,
  });

  final String? headerImageUrl;
  final String? headerLottieUrl;
  final String? splashImageUrl;
  final Color? accentColor;
  final String? greetingImageUrl;

  /// Every URL this theme loads, for pre-caching.
  List<String> get assetUrls => [
        headerImageUrl,
        headerLottieUrl,
        splashImageUrl,
        greetingImageUrl,
      ].whereType<String>().toList();

  static FestiveTheme? _fromJson(Object? json) {
    if (json is! Map) return null;
    final greeting = json['greeting'];
    return FestiveTheme(
      headerImageUrl: _url(json['headerImageUrl']),
      headerLottieUrl: _url(json['headerLottieUrl']),
      splashImageUrl: _url(json['splashImageUrl']),
      accentColor: _color(json['accentColor']),
      greetingImageUrl: greeting is Map ? _url(greeting['imageUrl']) : null,
    );
  }

  static String? _url(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static final _hexColor = RegExp(r'^#([0-9a-fA-F]{6})$');

  static Color? _color(Object? value) {
    if (value is! String) return null;
    final match = _hexColor.firstMatch(value.trim());
    if (match == null) return null;
    return Color(0xFF000000 | int.parse(match.group(1)!, radix: 16));
  }
}

class FestiveEvent {
  const FestiveEvent({
    required this.id,
    required this.start,
    required this.end,
    this.icon,
    this.theme,
  });

  final String id;

  /// One of [FestiveIconKey.all]; anything else means the default icon.
  final String? icon;

  /// Inclusive, date-only, local time.
  final DateTime start;
  final DateTime end;
  final FestiveTheme? theme;

  static FestiveEvent? _fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final start = _date(json['start']);
    final end = _date(json['end']);
    if (start == null || end == null) return null;
    final icon = json['icon'];
    return FestiveEvent(
      id: id,
      icon: icon is String ? icon : null,
      start: start,
      end: end,
      theme: FestiveTheme._fromJson(json['theme']),
    );
  }

  static final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static DateTime? _date(Object? value) {
    if (value is! String) return null;
    final match = _isoDate.firstMatch(value.trim());
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    final date = DateTime(y, m, d);
    // Reject rollovers such as 2027-13-40.
    if (date.year != y || date.month != m || date.day != d) return null;
    return date;
  }
}

class IconSwitchPolicy {
  const IconSwitchPolicy({
    this.enabled = true,
    this.blockedManufacturers = const [],
  });

  final bool enabled;
  final List<String> blockedManufacturers;

  static IconSwitchPolicy _fromJson(Object? json) {
    if (json is! Map) return const IconSwitchPolicy();
    final enabled = json['enabled'];
    final blocked = json['blockedManufacturers'];
    return IconSwitchPolicy(
      enabled: enabled is bool ? enabled : true,
      blockedManufacturers:
          blocked is List ? blocked.whereType<String>().toList() : const [],
    );
  }
}

/// The `festive_events` Remote Config value.
class FestiveConfig {
  const FestiveConfig({
    this.override,
    this.iconSwitch = const IconSwitchPolicy(),
    this.events = const [],
  });

  static const supportedVersion = 1;

  /// `null` follows the schedule, `"default"` turns everything off, an event
  /// id forces that event on.
  final String? override;
  final IconSwitchPolicy iconSwitch;
  final List<FestiveEvent> events;

  /// Returns `null` for missing, malformed or newer-version config, which the
  /// app treats as "no holiday".
  static FestiveConfig? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return _invalid('not an object');
      final version = json['version'];
      if (version is! int || version > supportedVersion) {
        return _invalid('unsupported version $version');
      }
      final override = json['override'];
      final events = json['events'];
      return FestiveConfig(
        override: override is String ? override : null,
        iconSwitch: IconSwitchPolicy._fromJson(json['iconSwitch']),
        events: events is List
            ? events
                .map(FestiveEvent._fromJson)
                .whereType<FestiveEvent>()
                .toList()
            : const [],
      );
    } on FormatException catch (e) {
      return _invalid(e.message);
    }
  }

  static FestiveConfig? _invalid(String reason) {
    AppUtils.logApp('FESTIVE CONFIG IGNORED: $reason');
    return null;
  }
}
