import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';

const specExample = '''
{
  "version": 1,
  "override": null,
  "events": [
    {
      "id": "lebaran_2027",
      "icon": "lebaran",
      "start": "2027-03-08",
      "end": "2027-03-14",
      "theme": {
        "headerImageUrl": "https://cdn.example/lebaran_header.webp",
        "headerLottieUrl": "https://cdn.example/ketupat.json",
        "splashImageUrl": "https://cdn.example/lebaran_splash.webp",
        "accentColor": "#0B6E4F",
        "greeting": { "imageUrl": "https://cdn.example/lebaran_greeting.webp" }
      }
    }
  ]
}
''';

String configWith(List<Map<String, dynamic>> events,
        {Map<String, dynamic>? extra}) =>
    jsonEncode({'version': 1, 'events': events, ...?extra});

void main() {
  test('parses the spec example', () {
    final config = FestiveConfig.tryParse(specExample)!;
    final event = config.events.single;
    expect(event.id, 'lebaran_2027');
    expect(event.icon, 'lebaran');
    expect(event.start, DateTime(2027, 3, 8));
    expect(event.end, DateTime(2027, 3, 14));
    expect(event.theme!.accentColor, const Color(0xFF0B6E4F));
    expect(event.theme!.greetingImageUrl, endsWith('lebaran_greeting.webp'));
    expect(event.theme!.assetUrls, hasLength(4));
    expect(config.override, isNull);
  });

  test('null, empty and malformed JSON return null', () {
    expect(FestiveConfig.tryParse(null), isNull);
    expect(FestiveConfig.tryParse(''), isNull);
    expect(FestiveConfig.tryParse('{not json'), isNull);
    expect(FestiveConfig.tryParse('[]'), isNull);
  });

  test('version above 1 returns null', () {
    expect(FestiveConfig.tryParse('{"version":2,"events":[]}'), isNull);
  });

  test('missing iconSwitch defaults to enabled with no blocked brands', () {
    final config = FestiveConfig.tryParse(configWith([]))!;
    expect(config.iconSwitch.enabled, isTrue);
    expect(config.iconSwitch.blockedManufacturers, isEmpty);
  });

  test('iconSwitch values are read', () {
    final config = FestiveConfig.tryParse(configWith([], extra: {
      'iconSwitch': {
        'enabled': false,
        'blockedManufacturers': ['xiaomi', 'OPPO'],
      },
    }))!;
    expect(config.iconSwitch.enabled, isFalse);
    expect(config.iconSwitch.blockedManufacturers, ['xiaomi', 'OPPO']);
  });

  test('event with bad date is skipped, others kept', () {
    final config = FestiveConfig.tryParse(configWith([
      {'id': 'bad', 'start': '2027-13-40', 'end': '2027-12-31'},
      {'id': 'good', 'start': '2027-02-06', 'end': '2027-02-08'},
    ]))!;
    expect(config.events.map((e) => e.id), ['good']);
  });

  test('event missing id is skipped', () {
    final config = FestiveConfig.tryParse(configWith([
      {'start': '2027-02-06', 'end': '2027-02-08'},
    ]))!;
    expect(config.events, isEmpty);
  });

  test('empty-string urls parse as null', () {
    final config = FestiveConfig.tryParse(configWith([
      {
        'id': 'imlek_2027',
        'start': '2027-02-06',
        'end': '2027-02-08',
        'theme': {
          'headerImageUrl': '',
          'greeting': {'imageUrl': ''}
        },
      },
    ]))!;
    final theme = config.events.single.theme!;
    expect(theme.headerImageUrl, isNull);
    expect(theme.greetingImageUrl, isNull);
    expect(theme.assetUrls, isEmpty);
  });

  test(
      'accentColor accepts #RRGGBB only; invalid gives null color but keeps event',
      () {
    final config = FestiveConfig.tryParse(configWith([
      {
        'id': 'a',
        'start': '2027-02-06',
        'end': '2027-02-08',
        'theme': {'accentColor': 'red'},
      },
      {
        'id': 'b',
        'start': '2027-02-06',
        'end': '2027-02-08',
        'theme': {'accentColor': '#FFF'},
      },
    ]))!;
    expect(config.events, hasLength(2));
    expect(config.events[0].theme!.accentColor, isNull);
    expect(config.events[1].theme!.accentColor, isNull);
  });

  test('override string is kept', () {
    final config =
        FestiveConfig.tryParse(configWith([], extra: {'override': 'default'}))!;
    expect(config.override, 'default');
  });
}
