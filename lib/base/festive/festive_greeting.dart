import 'dart:async';

import 'package:MyRoyal/base/festive/festive_asset_cache.dart';
import 'package:MyRoyal/base/festive/festive_config.dart';
import 'package:MyRoyal/base/utils/dialog/app_dialog.dart';
import 'package:MyRoyal/base/utils/storage/app_storage.dart';

/// Shows a holiday's greeting popup once per event id per install.
///
/// Waits (without using up the "once") while another dialog is open or the
/// image isn't downloaded yet; the next Home visit tries again.
class FestiveGreeting {
  FestiveGreeting({
    required AppStorage storage,
    required AppDialog dialog,
    required FestiveAssetCache assetCache,
    required bool Function() isDialogOpen,
  })  : _storage = storage,
        _dialog = dialog,
        _assetCache = assetCache,
        _isDialogOpen = isDialogOpen;

  final AppStorage _storage;
  final AppDialog _dialog;
  final FestiveAssetCache _assetCache;
  final bool Function() _isDialogOpen;

  /// Ids claimed in this session, so overlapping calls can't both show.
  final _claimed = <String>{};

  static String storageKey(String eventId) => 'festive_greeting_shown_$eventId';

  /// Returns `true` if the popup was shown.
  Future<bool> maybeShow(FestiveEvent? event) async {
    final url = event?.theme?.greetingImageUrl;
    if (event == null || url == null) return false;
    if (_claimed.contains(event.id) || _isDialogOpen()) return false;
    _claimed.add(event.id);

    if (await _storage.read(storageKey(event.id)) != null) return false;
    // Re-check the dialog: one may have opened while we were waiting.
    if (await _assetCache.cachedFile(url) == null || _isDialogOpen()) {
      _claimed.remove(event.id);
      return false;
    }

    await _storage.write(storageKey(event.id), '1');
    // showEventDialog completes when the user closes it; don't wait for that.
    unawaited(_dialog.showEventDialog(imageUrl: url, isImg: true));
    return true;
  }
}
