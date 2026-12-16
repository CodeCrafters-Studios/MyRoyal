import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/festive_resolver.dart';

FestiveEvent event(String id, DateTime start, DateTime end, {String? icon}) =>
    FestiveEvent(id: id, start: start, end: end, icon: icon);

final imlek = event('imlek_2027', DateTime(2027, 2, 6), DateTime(2027, 2, 8),
    icon: 'imlek');
final natal = event(
    'natal_2026', DateTime(2026, 12, 24), DateTime(2026, 12, 31),
    icon: 'natal');
final tahunBaru = event(
    'tahun_baru_2027', DateTime(2026, 12, 31), DateTime(2027, 1, 2),
    icon: 'tahun_baru');

void main() {
  group('resolveActiveEvent', () {
    final config = FestiveConfig(events: [imlek]);

    test('start and end dates are inclusive', () {
      expect(resolveActiveEvent(config, DateTime(2027, 2, 6, 0, 0)), imlek);
      expect(resolveActiveEvent(config, DateTime(2027, 2, 8, 23, 59)), imlek);
      expect(resolveActiveEvent(config, DateTime(2027, 2, 9)), isNull);
      expect(resolveActiveEvent(config, DateTime(2027, 2, 5, 23, 59)), isNull);
    });

    test('first matching event wins on overlap', () {
      final overlap = FestiveConfig(events: [natal, tahunBaru]);
      expect(resolveActiveEvent(overlap, DateTime(2026, 12, 31)), natal);
      expect(resolveActiveEvent(overlap, DateTime(2027, 1, 1)), tahunBaru);
    });

    test('override default returns null even inside an event', () {
      final off = FestiveConfig(override: 'default', events: [imlek]);
      expect(resolveActiveEvent(off, DateTime(2027, 2, 6)), isNull);
    });

    test('override id forces that event outside its dates', () {
      final forced =
          FestiveConfig(override: 'imlek_2027', events: [natal, imlek]);
      expect(resolveActiveEvent(forced, DateTime(2026, 12, 25)), imlek);
    });

    test('unknown override id falls back to schedule', () {
      final unknown = FestiveConfig(override: 'nope', events: [imlek]);
      expect(resolveActiveEvent(unknown, DateTime(2027, 2, 7)), imlek);
      expect(resolveActiveEvent(unknown, DateTime(2027, 3, 1)), isNull);
    });

    test('null config returns null', () {
      expect(resolveActiveEvent(null, DateTime(2027, 2, 7)), isNull);
    });
  });

  group('resolveIconKey', () {
    const config = FestiveConfig();

    test('known icon key is used', () {
      expect(resolveIconKey(config, imlek, 'samsung'), 'imlek');
    });

    test('no event resolves to default', () {
      expect(resolveIconKey(config, null, 'samsung'), 'default');
      expect(resolveIconKey(null, null, 'samsung'), 'default');
    });

    test('unknown icon key resolves to default', () {
      final ramadan = event('r', DateTime(2027, 2, 1), DateTime(2027, 3, 1),
          icon: 'ramadan');
      expect(resolveIconKey(config, ramadan, 'samsung'), 'default');
    });

    test('theme-only event (icon null) resolves to default', () {
      final themeOnly =
          event('anniv', DateTime(2027, 5, 1), DateTime(2027, 5, 2));
      expect(resolveIconKey(config, themeOnly, 'samsung'), 'default');
    });

    test('iconSwitch disabled resolves to default', () {
      const off = FestiveConfig(iconSwitch: IconSwitchPolicy(enabled: false));
      expect(resolveIconKey(off, imlek, 'samsung'), 'default');
    });

    test('blocked manufacturer matched case-insensitively', () {
      const blocked = FestiveConfig(
          iconSwitch: IconSwitchPolicy(blockedManufacturers: ['xiaomi']));
      expect(resolveIconKey(blocked, imlek, 'Xiaomi'), 'default');
      expect(resolveIconKey(blocked, imlek, 'samsung'), 'imlek');
    });
  });

  group('eventsToPrecache', () {
    final config = FestiveConfig(events: [natal, imlek]);

    test('precache includes event starting within 3 days', () {
      expect(eventsToPrecache(config, DateTime(2027, 2, 3)), [imlek]);
      expect(eventsToPrecache(config, DateTime(2027, 2, 2)), isEmpty);
    });

    test('precache includes the active event', () {
      expect(eventsToPrecache(config, DateTime(2027, 2, 7)), [imlek]);
      expect(eventsToPrecache(config, DateTime(2026, 12, 25)), [natal]);
    });

    test('precache follows the kill switch', () {
      final off = FestiveConfig(override: 'default', events: [imlek]);
      expect(eventsToPrecache(off, DateTime(2027, 2, 7)), isEmpty);
    });

    test('null config precaches nothing', () {
      expect(eventsToPrecache(null, DateTime(2027, 2, 7)), isEmpty);
    });
  });
}
