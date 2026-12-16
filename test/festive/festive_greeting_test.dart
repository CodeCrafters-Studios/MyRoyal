import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/festive/festive_greeting.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/base/utils/storage/app_storage.dart';

class FakeStorage implements AppStorage {
  final values = <String, String>{};
  Completer<void>? writeGate;

  @override
  Future<String?> read(String key,
          {StorageType type = StorageType.hive}) async =>
      values[key];

  @override
  Future<void> write(String key, String value,
      {StorageType type = StorageType.hive}) async {
    await writeGate?.future;
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDialog implements AppDialog {
  final shown = <String?>[];

  @override
  Future<void> showEventDialog(
      {String? imageUrl, bool? isImg, Function()? onPress}) async {
    expect(isImg, isTrue);
    shown.add(imageUrl);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCache implements FestiveAssetCache {
  FakeCache({this.cached = true});
  bool cached;
  void Function()? onLookup;
  @override
  Future<void> precache(List<String> urls) async {}
  @override
  Future<File?> cachedFile(String url) async {
    onLookup?.call();
    return cached ? File('/tmp/greeting.webp') : null;
  }
}

FestiveEvent event(String id, {String? greetingUrl}) => FestiveEvent(
      id: id,
      start: DateTime(2027, 2, 6),
      end: DateTime(2027, 2, 8),
      theme: FestiveTheme(greetingImageUrl: greetingUrl),
    );

void main() {
  late FakeStorage storage;
  late FakeDialog dialog;
  late FakeCache cache;
  late bool dialogOpen;

  FestiveGreeting build() => FestiveGreeting(
        storage: storage,
        dialog: dialog,
        assetCache: cache,
        isDialogOpen: () => dialogOpen,
      );

  setUp(() {
    storage = FakeStorage();
    dialog = FakeDialog();
    cache = FakeCache();
    dialogOpen = false;
  });

  const url = 'https://cdn.example/imlek_greeting.webp';

  test('shows once then never again for same id', () async {
    expect(
        await build().maybeShow(event('imlek_2027', greetingUrl: url)), isTrue);
    expect(dialog.shown, [url]);
    expect(storage.values['festive_greeting_shown_imlek_2027'], '1');

    // A new instance, as on the next app launch.
    expect(await build().maybeShow(event('imlek_2027', greetingUrl: url)),
        isFalse);
    expect(dialog.shown, [url]);
  });

  test('different id shows again', () async {
    final greeting = build();
    await greeting.maybeShow(event('imlek_2027', greetingUrl: url));
    expect(await greeting.maybeShow(event('imlek_2028', greetingUrl: url)),
        isTrue);
    expect(dialog.shown, hasLength(2));
  });

  test('no greeting url or null event does nothing', () async {
    final greeting = build();
    expect(await greeting.maybeShow(null), isFalse);
    expect(await greeting.maybeShow(event('imlek_2027')), isFalse);
    expect(dialog.shown, isEmpty);
    expect(storage.values, isEmpty);
  });

  test('greeting not shown twice in one session even if storage write is slow',
      () async {
    storage.writeGate = Completer<void>();
    final greeting = build();
    final first = greeting.maybeShow(event('imlek_2027', greetingUrl: url));
    final second = greeting.maybeShow(event('imlek_2027', greetingUrl: url));
    storage.writeGate!.complete();
    expect(await Future.wait([first, second]), unorderedEquals([true, false]));
    expect(dialog.shown, [url]);
  });

  test('skips while another dialog is open, shows on a later visit', () async {
    dialogOpen = true;
    final greeting = build();
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isFalse);
    expect(storage.values, isEmpty);

    dialogOpen = false;
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isTrue);
  });

  test('skips until the greeting image is downloaded', () async {
    cache.cached = false;
    final greeting = build();
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isFalse);
    expect(storage.values, isEmpty);

    cache.cached = true;
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isTrue);
  });

  test('skips if another dialog opened while checking', () async {
    cache.onLookup = () => dialogOpen = true;
    final greeting = build();
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isFalse);
    expect(storage.values, isEmpty);

    cache.onLookup = null;
    dialogOpen = false;
    expect(await greeting.maybeShow(event('imlek_2027', greetingUrl: url)),
        isTrue);
  });
}
