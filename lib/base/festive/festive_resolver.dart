import 'package:MyRoyal/base/festive/festive_config.dart';

/// `override` value that turns every festive feature off.
const festiveKillSwitch = 'default';

/// How far ahead a holiday's theme assets are downloaded.
const festivePrecacheLeadDays = 3;

DateTime _dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

bool _covers(FestiveEvent event, DateTime day) =>
    !day.isBefore(event.start) && !day.isAfter(event.end);

/// The holiday that applies on [now]'s calendar date, or `null`.
///
/// Override first (`"default"` → none, a known id → that event), then the
/// first event in list order whose inclusive date range covers today.
FestiveEvent? resolveActiveEvent(FestiveConfig? config, DateTime now) {
  if (config == null) return null;
  final override = config.override;
  if (override == festiveKillSwitch) return null;
  if (override != null) {
    for (final event in config.events) {
      if (event.id == override) return event;
    }
  }
  final today = _dateOnly(now);
  for (final event in config.events) {
    if (_covers(event, today)) return event;
  }
  return null;
}

/// The launcher icon key to show: the event's icon when it is bundled and
/// icon switching is allowed on this [manufacturer], otherwise the default.
String resolveIconKey(
  FestiveConfig? config,
  FestiveEvent? event,
  String manufacturer,
) {
  final icon = event?.icon;
  if (icon == null || !FestiveIconKey.all.contains(icon)) {
    return FestiveIconKey.fallback;
  }
  final policy = config?.iconSwitch ?? const IconSwitchPolicy();
  if (!policy.enabled) return FestiveIconKey.fallback;
  final brand = manufacturer.toLowerCase();
  if (policy.blockedManufacturers.any((b) => b.toLowerCase() == brand)) {
    return FestiveIconKey.fallback;
  }
  return icon;
}

/// The active holiday plus any that start within
/// [festivePrecacheLeadDays] days, whose assets should be downloaded now.
List<FestiveEvent> eventsToPrecache(FestiveConfig? config, DateTime now) {
  if (config == null || config.override == festiveKillSwitch) return const [];
  final active = resolveActiveEvent(config, now);
  final today = _dateOnly(now);
  final horizon = today.add(const Duration(days: festivePrecacheLeadDays));
  return [
    if (active != null) active,
    for (final event in config.events)
      if (event != active &&
          event.start.isAfter(today) &&
          !event.start.isAfter(horizon))
        event,
  ];
}
