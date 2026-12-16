# Festive App Icon & In-App Theme Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Switch the Android launcher icon and dress the app for Indonesian holidays on a schedule set in Firebase Remote Config, with no app update.

**Architecture:**
- A pure Dart core parses one Remote Config JSON key and resolves today's holiday and icon.
- A GetX service publishes the active holiday and tells Android which icon it wants, over a
  MethodChannel. Android applies the icon only when the app goes to the background, using
  `activity-alias` entries.
- Home header, splash and a greeting popup read the active holiday's server images, and fall back
  to the normal look.

**Tech Stack:** Flutter, GetX, firebase_remote_config, cached_network_image + flutter_cache_manager, lottie, Hive (`AppStorage`), Kotlin (`MainActivity`).

**Spec:** `docs/superpowers/specs/2026-12-16-festive-app-icon-design.md`

## Global Constraints

**Remote Config**
- Keys: `festive_events` (prod) and `festive_events_dev` (dev, `EnvironmentType.development`).
- Supported schema `version`: `1`. A higher version, or malformed JSON → no event, and log it with
  `AppUtils.logApp`.
- Dates: `start` and `end` are inclusive, `yyyy-MM-dd`, compared to the device's local calendar
  date.
- Overlapping events: the first matching event in `events` wins.
- `override`:
  - `null` → follow the schedule.
  - `"default"` → kill switch: no event, default icon.
  - An event `id` → force that event on, ignoring its dates.
  - Any other value → treat as `null`.
- `iconSwitch.enabled == false`, or `Build.MANUFACTURER` (case-insensitive) in
  `iconSwitch.blockedManufacturers` → default icon. The theme is unaffected.

**Icons**
- Bundled icon keys, which are permanent: `default`, `tahun_baru`, `imlek`, `lebaran`, `hut_ri`,
  `natal`. An unknown or null `icon` → `default`.
- Alias names, which are permanent once shipped: `.LauncherDefault`, `.LauncherTahunBaru`,
  `.LauncherImlek`, `.LauncherLebaran`, `.LauncherHutRi`, `.LauncherNatal`.
- The icon is only ever applied in `MainActivity.onStop`, never while the app is in the
  foreground. Both `setComponentEnabledSetting` calls use `PackageManager.DONT_KILL_APP`.
- The current release's launcher entry (`.MainActivity`) is not disabled. It only loses its
  `LAUNCHER` category.

**Network and fallbacks**
- Splash and Home never await a network image. Any missing or broken image → the normal look.
- Pre-cache a holiday's theme assets when it is active, or when it starts within 3 days.

**Scope**
- iOS: icon switching is a no-op. The theme works on iOS too, as it is pure Flutter.
- Remove the unused `showEvent()` getter from `MellotippetFirebaseRemoteConfig`.

## Review Focus

1. **A user updates from the current release** (launcher was `.MainActivity`). After the update,
   the app must still appear in the app drawer exactly once, and pinned home-screen shortcuts must
   still open the app. → Task 4 device checklist, item U1.
2. **The app goes to the background for an in-app picker or camera** (`onStop` fires mid-flow).
   The icon switch must not close the app or lose the picker result. → Task 4 checklist, item P1.
3. **The day rolls over while the app sits in the background.** On resume, the holiday must be
   re-resolved without restarting the app. → Task 3 test
   `onAppResumed re-resolves when the calendar day changed`.
4. **An event has a `theme` with only some fields, or an empty-string URL.** Each surface falls
   back on its own, and `""` is treated as absent. → Task 1 test
   `empty-string urls parse as null`.
5. **The same greeting `id` arrives again after an app reinstall or a config refresh.** It is
   shown once per install per id, never twice in one session. → Task 6 test
   `greeting not shown twice in one session even if storage write is slow`.

---

## File Structure

| File | Responsibility |
|---|---|
| `lib/base/festive/festive_config.dart` | Models `FestiveConfig`, `FestiveEvent`, `FestiveTheme`, `IconSwitchPolicy`, `FestiveIconKey`; `FestiveConfig.tryParse` |
| `lib/base/festive/festive_resolver.dart` | Pure functions: active event, icon key, pre-cache candidates |
| `lib/base/festive/app_icon_switcher.dart` | `AppIconSwitcher` interface, MethodChannel and no-op implementations |
| `lib/base/festive/festive_event_service.dart` | GetX service wiring config + clock + switcher + precache |
| `lib/base/festive/festive_asset_cache.dart` | Pre-cache and cache lookup over `DefaultCacheManager` |
| `lib/base/festive/widgets/festive_header_background.dart` | Home header backdrop (gradient → image + scrim → Lottie) |
| `lib/base/festive/festive_greeting.dart` | Once-per-event greeting logic |
| `android/app/src/main/kotlin/com/myroyal/AppIconController.kt` | Stores the wanted alias, applies it in `onStop` |
| `docs/festive-events-remote-config.md` | Ops guide: keys, schema, example, kill switches |
| Tests | `test/festive/*_test.dart` |

---

### Task 1: Config models and parsing

**Files:**
- Create: `lib/base/festive/festive_config.dart`
- Test: `test/festive/festive_config_test.dart`

**Interfaces:**
- Produces:
  - `class FestiveIconKey { static const all = ['default','tahun_baru','imlek','lebaran','hut_ri','natal']; static const fallback = 'default'; }`
  - `class FestiveTheme { final String? headerImageUrl, headerLottieUrl, splashImageUrl; final Color? accentColor; final String? greetingImageUrl; List<String> get assetUrls; }`
    - `assetUrls` returns the non-null URLs.
  - `class FestiveEvent { final String id; final String? icon; final DateTime start, end; final FestiveTheme? theme; }`
    - `start` and `end` are date-only `DateTime`s, local time.
  - `class IconSwitchPolicy { final bool enabled; final List<String> blockedManufacturers; }`
    - Defaults: `enabled: true`, `blockedManufacturers: []`.
  - `class FestiveConfig { final String? override; final IconSwitchPolicy iconSwitch; final List<FestiveEvent> events; static FestiveConfig? tryParse(String? raw); }`

- [ ] **Step 1: Write the failing tests** in `test/festive/festive_config_test.dart`:
  - `parses the spec example`: the spec's `lebaran_2027` JSON gives:
    - `events.single.id == 'lebaran_2027'`
    - `start == DateTime(2027,3,8)`, `end == DateTime(2027,3,14)`
    - `theme!.accentColor == const Color(0xFF0B6E4F)`
    - `theme!.greetingImageUrl` ends with `lebaran_greeting.webp`
  - `null, empty and malformed JSON return null`: `tryParse(null)`, `tryParse('')` and
    `tryParse('{not json')` all return `null`.
  - `version above 1 returns null`: `{"version":2,"events":[]}` → `null`.
  - `missing iconSwitch defaults to enabled with no blocked brands`.
  - `event with bad date is skipped, others kept`: two events, one with `"start":"2027-13-40"` →
    `events.length == 1`.
  - `empty-string urls parse as null`: `"headerImageUrl": ""` → `theme!.headerImageUrl == null`,
    and `assetUrls` is empty.
  - `accentColor accepts #RRGGBB only; invalid gives null color but keeps event`.

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/festive/festive_config_test.dart`

  Expected: FAIL. The import is not found.

- [ ] **Step 3: Implement the models and `FestiveConfig.tryParse` in `lib/base/festive/festive_config.dart`**

  Use `jsonDecode` inside a try/catch. Parse each event on its own, so one bad event doesn't drop
  the rest. Parse dates with `DateTime.tryParse` and normalise them to `DateTime(y,m,d)`.

- [ ] **Step 4: Run to verify they pass**

  Run: `flutter test test/festive/festive_config_test.dart` — expected PASS.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/base/festive/festive_config.dart test/festive/festive_config_test.dart
  git commit -m "feat(festive): parse festive_events remote config"
  ```

### Task 2: Resolver

**Files:**
- Create: `lib/base/festive/festive_resolver.dart`
- Test: `test/festive/festive_resolver_test.dart`

**Interfaces:**
- Consumes: Task 1 models.
- Produces:
  - `FestiveEvent? resolveActiveEvent(FestiveConfig? config, DateTime now)`
  - `String resolveIconKey(FestiveConfig? config, FestiveEvent? event, String manufacturer)`
  - `List<FestiveEvent> eventsToPrecache(FestiveConfig? config, DateTime now)`
    - Returns the active event, plus any event starting within 3 days.

- [ ] **Step 1: Write the failing tests**

  **Active event**
  - `start and end dates are inclusive`: with an event from 2027-02-06 to 2027-02-08:
    - `DateTime(2027,2,6,0,0)` → that event
    - `DateTime(2027,2,8,23,59)` → that event
    - `DateTime(2027,2,9)` → `null`
  - `first matching event wins on overlap`: natal (12-24..12-31) is listed before tahun_baru
    (12-31..01-02). At `DateTime(2026,12,31)` → natal.
  - `override default returns null even inside an event`
  - `override id forces that event outside its dates`
  - `unknown override id falls back to schedule`
  - `null config returns null`

  **Icon key**
  - `unknown icon key resolves to default`: `icon: 'ramadan'` → `'default'`.
  - `theme-only event (icon null) resolves to default`
  - `iconSwitch disabled resolves to default`
  - `blocked manufacturer matched case-insensitively`: blocked `['xiaomi']`, manufacturer
    `'Xiaomi'` → `'default'`.

  **Pre-cache**
  - `precache includes event starting within 3 days`: at `DateTime(2027,2,3)`, Imlek starting
    2027-02-06 is included. At `DateTime(2027,2,2)` it is not.

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/festive/festive_resolver_test.dart`

  Expected: FAIL.

- [ ] **Step 3: Implement the three functions in `lib/base/festive/festive_resolver.dart`**

  Compare on `DateTime(now.year, now.month, now.day)`.

- [ ] **Step 4: Run to verify they pass** — same command, PASS.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/base/festive/festive_resolver.dart test/festive/festive_resolver_test.dart
  git commit -m "feat(festive): resolve active holiday and icon key"
  ```

### Task 3: FestiveEventService, Remote Config getter, asset cache, ops doc

**Files:**
- Create:
  - `lib/base/festive/app_icon_switcher.dart`
  - `lib/base/festive/festive_asset_cache.dart`
  - `lib/base/festive/festive_event_service.dart`
  - `docs/festive-events-remote-config.md`
- Modify:
  - `lib/base/initialization/firebase_remote_config.dart`: add the getter, remove `showEvent()`.
  - `lib/base/initialization/app_setup.dart`: register the service after `firebaseRemoteConfig`.
  - `pubspec.yaml`: add `flutter_cache_manager` at the version already in `pubspec.lock`.
- Test: `test/festive/festive_event_service_test.dart`

**Interfaces:**
- Consumes: Tasks 1 and 2.
- Produces:
  - `abstract class AppIconSwitcher { Future<void> setDesiredIcon(String key); }`
    - `MethodChannelAppIconSwitcher` uses channel `myroyal/app_icon`, method `setDesiredIcon`,
      arg `{'key': key}`, and swallows `PlatformException` with a log.
    - `NoopAppIconSwitcher` does nothing.
  - `abstract class FestiveAssetCache { Future<void> precache(List<String> urls); Future<File?> cachedFile(String url); }`
    - `DefaultFestiveAssetCache` is built over `DefaultCacheManager()`, using `downloadFile` and
      `getFileFromCache`.
  - `String MellotippetFirebaseRemoteConfig.getFestiveEventsRaw({required bool isDev})`
  - `class FestiveEventService extends GetxService`:
    - Constructor:
      ```
      FestiveEventService({
        required String Function() readRaw,
        required Stream<void> configUpdates,
        required DateTime Function() now,
        required AppIconSwitcher iconSwitcher,
        required FestiveAssetCache assetCache,
        required String manufacturer,
      })
      ```
    - `final Rxn<FestiveEvent> activeEvent`
    - `Future<void> refresh()`
    - `Future<void> onAppResumed()`
    - It mixes in `WidgetsBindingObserver`. On `AppLifecycleState.resumed` it calls
      `onAppResumed`.
    - `onInit` calls `refresh()` and subscribes to `configUpdates`.

- [ ] **Step 1: Write the failing tests**

  Use fakes for the switcher, cache, clock and raw string.
  - `refresh publishes active event and sends icon key`: raw has Imlek and now is 2027-02-06 →
    `activeEvent.value!.id == 'imlek_2027'`, and the switcher received `'imlek'`.
  - `refresh with no event sends default`
  - `config update triggers refresh`: push onto the `configUpdates` stream → the switcher gets the
    new key.
  - `onAppResumed re-resolves when the calendar day changed`: the clock moves from 2027-02-05 to
    2027-02-06 → `activeEvent` becomes Imlek.
  - `onAppResumed same day does not call switcher again`
  - `refresh precaches assetUrls of eventsToPrecache`
  - `precache failure does not throw`

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/festive/festive_event_service_test.dart` — FAIL.

- [ ] **Step 3: Implement the switcher, the asset cache, the service and the Remote Config getter**

  - The getter reads `festive_events_dev` when `isDev` is true, and `festive_events` otherwise.
  - In `app_setup.dart`, build the service with:
    - `readRaw`: `() => firebaseRemoteConfig.getFestiveEventsRaw(isDev: envConfig.environment == EnvironmentType.development)`
    - `configUpdates`: `FirebaseRemoteConfig.instance.onConfigUpdated.map((_) {})`
    - `now`: `DateTime.now`
    - `iconSwitcher`: `Platform.isAndroid ? MethodChannelAppIconSwitcher() : NoopAppIconSwitcher()`
    - `manufacturer`: `(await deviceInfoPlugin.androidInfo).manufacturer` on Android, `''`
      elsewhere
    - Register it with `permanent: true`.
  - The existing listener in `firebase_remote_config.dart` already activates updates. The service
    re-reads after that, so subscribe with a short delay or after `activate()` completes. Your
    call; the test only checks that an update leads to a refresh.

- [ ] **Step 4: Write `docs/festive-events-remote-config.md`**

  For the people who edit Remote Config. Include:
  - both keys, and which build reads each
  - the full schema with the spec example
  - the bundled icon keys
  - override and kill-switch recipes ("turn everything off", "icons off for Xiaomi", "test Imlek
    on dev today")
  - the image size table from the spec
  - a warning that new icon keys need an app release

- [ ] **Step 5: Run the whole festive suite**

  Run: `flutter test test/festive/` — PASS. Also run `flutter analyze lib/base/festive` with no
  new issues.

- [ ] **Step 6: Commit**

  ```bash
  git add lib/base/festive test/festive lib/base/initialization pubspec.yaml pubspec.lock docs/festive-events-remote-config.md
  git commit -m "feat(festive): festive event service wired to remote config"
  ```

### Task 4: Android aliases and native icon switch

**Files:**
- Modify: `android/app/src/main/AndroidManifest.xml`
- Create: `android/app/src/main/kotlin/com/myroyal/AppIconController.kt`
- Modify: `android/app/src/main/kotlin/com/myroyal/MainActivity.kt`
- Add: `android/app/src/main/res/mipmap-*/ic_launcher_<key>.png` (plus `_round`) and
  `mipmap-anydpi-v26/ic_launcher_<key>.xml`, with foreground, background and monochrome layers,
  for each holiday key.

**Interfaces:**
- Consumes: channel `myroyal/app_icon`, method `setDesiredIcon`, arg `key` (Task 3).
- Produces:
  ```
  object AppIconController {
      val aliasByKey: Map<String, String>
      fun setDesired(context: Context, key: String)
      fun applyIfNeeded(context: Context)
  }
  ```
  `aliasByKey` maps the icon keys to `"com.myroyal.LauncherDefault"` and so on.

- [ ] **Step 1: Edit the manifest**

  - Move the `MAIN` + `LAUNCHER` intent-filter from `.MainActivity` into six `<activity-alias>`
    entries. Each has:
    - `android:targetActivity=".MainActivity"`
    - `android:exported="true"`
    - `android:icon` / `android:roundIcon` set to `@mipmap/ic_launcher_<key>`
      (`@mipmap/ic_launcher` for `.LauncherDefault`)
    - `android:enabled`: `true` for `.LauncherDefault` only.
  - Keep a separate intent-filter with `com.google.firebase.MESSAGING_EVENT` on `.MainActivity`.
  - **Before the icon art arrives**, holiday aliases may point at `@mipmap/ic_launcher` for
    development only. Task 7's release gate blocks shipping like that.

- [ ] **Step 2: Implement `AppIconController`**

  - `setDesired` writes the alias for `key` (unknown key → default) to SharedPreferences
    `festive_icon`, under the key `desired`.
  - `applyIfNeeded`:
    - Reads `desired`.
    - Finds the currently enabled alias via `getComponentEnabledSetting`. Default-state aliases
      count as their manifest `enabled` value.
    - If they differ, enables `desired` first, then disables every other alias. All calls use
      `COMPONENT_ENABLED_STATE_*` + `DONT_KILL_APP`.
    - Wraps everything in try/catch, logging with `Log.w("AppIcon", …)`.

- [ ] **Step 3: Wire `MainActivity`**

  - In `configureFlutterEngine`, register a `MethodChannel("myroyal/app_icon")` that handles
    `setDesiredIcon` → `AppIconController.setDesired(this, key)`, and returns `result.success(null)`.
  - Override `onStop()` to call `AppIconController.applyIfNeeded(this)` when `!isChangingConfigurations`.

- [ ] **Step 4: Build**

  Run: `flutter build apk --flavor dev -t lib/main_dev.dart --debug` — BUILD SUCCESSFUL.

  Then run `flutter test` — all existing tests PASS.

- [ ] **Step 5: Device checklist**

  Set `festive_events_dev` with `override: "imlek_2027"` on a test event. Record the results in
  the PR description. Test on Samsung One UI, Xiaomi HyperOS/MIUI and Oppo ColorOS. On each phone:
  - **S1:** Open the app, then press Home. The drawer icon becomes Imlek, the app is not killed,
    and a pinned home shortcut is either updated or still opens the app. Note which.
  - **S2:** Set `override: "default"`, then reopen and leave the app. The icon returns to default.
  - **P1:** Inside the app, open the camera or image picker used by attendance/OCR, then come back.
    The app keeps its state, and the picker result arrives.
  - **U1:** Install the current Play Store release, pin its icon, then install this build over it.
    The app appears exactly once in the drawer, and the old pinned shortcut still opens the app.
    Note it if the launcher removed the shortcut.
  - **W1:** Tapping the attendance home widget and tapping a push notification both still open the
    app correctly.

  If S1 or U1 removes a shortcut on a brand, list that brand in the doc from Task 3 as a candidate
  for `blockedManufacturers`.

- [ ] **Step 6: Commit**

  ```bash
  git add android/app/src/main
  git commit -m "feat(festive): android launcher aliases and background icon switch"
  ```

### Task 5: Home header and splash theming

**Files:**
- Create: `lib/base/festive/widgets/festive_header_background.dart`
- Modify:
  - `lib/app/modules/home/presentation/views/home_view.dart` (`_buildHeader`, notification badge
    color)
  - `lib/app/modules/splash/views/splash_view.dart`
  - `lib/app/modules/splash/controllers/splash_controller.dart`
- Test: `test/festive/festive_header_background_test.dart`, `test/festive/splash_festive_test.dart`

**Interfaces:**
- Consumes: `FestiveEventService.activeEvent`, `FestiveAssetCache.cachedFile` (Task 3).
- Produces:
  - `FestiveHeaderBackground({FestiveTheme? theme, required Widget child})`, which paints a stack:
    1. the existing `primary`→`primary2` gradient
    2. `CachedNetworkImage(BoxFit.cover)` with a `Colors.black` scrim at 0.35 opacity
    3. `Lottie.network(repeat: false)`
    4. `child`
  - `SplashController.festiveSplashFile` (`Rxn<File>`), filled from
    `assetCache.cachedFile(theme.splashImageUrl)` in `onInit` without blocking the splash flow.

- [ ] **Step 1: Write the failing tests**
  - `no theme renders gradient only`: no `CachedNetworkImage` and no `LottieBuilder` is found.
  - `header image url renders cached image and scrim`
  - `lottie url renders lottie`
  - `child is always on top and tappable`: tap a child button inside → its callback fires.
  - Splash:
    - `cached splash file replaces background asset`: a fake cache returns a temp file →
      `Image.file` is found and `img_bg_page.png` is not.
    - `cache miss keeps default background`

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/festive/festive_header_background_test.dart test/festive/splash_festive_test.dart` — FAIL.

- [ ] **Step 3: Implement**

  - Wrap `_buildHeader`'s content with `FestiveHeaderBackground`, inside an
    `Obx(() => … Get.find<FestiveEventService>().activeEvent.value?.theme)`.
  - The notification badge uses `theme?.accentColor ?? red`.
  - Image and Lottie `errorBuilder`s return `SizedBox.shrink()`.

- [ ] **Step 4: Run to verify they pass** — same command, PASS. Also run `flutter test` (full
  suite) — PASS.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/base/festive/widgets lib/app/modules/home lib/app/modules/splash test/festive
  git commit -m "feat(festive): festive home header and splash background"
  ```

### Task 6: Greeting popup once per event

**Files:**
- Create: `lib/base/festive/festive_greeting.dart`
- Modify: `lib/app/modules/home/presentation/controllers/home_controller.dart` (call it from
  `onReady`)
- Test: `test/festive/festive_greeting_test.dart`

**Interfaces:**
- Consumes: `AppStorage.read/write`, `AppDialog.showEventDialog(imageUrl:, isImg: true)`,
  `FestiveEvent`.
- Produces: `class FestiveGreeting { FestiveGreeting({required AppStorage storage, required AppDialog dialog}); Future<bool> maybeShow(FestiveEvent? event); }`
  - Returns `true` if the popup was shown.
  - Storage key: `festive_greeting_shown_<event.id>`, value `'1'`.

- [ ] **Step 1: Write the failing tests** (with fake storage and a fake dialog)
  - `shows once then never again for same id`
  - `different id shows again`
  - `no greeting url or null event does nothing`
  - `greeting not shown twice in one session even if storage write is slow`: call `maybeShow`
    twice without awaiting the first → the dialog is shown once. Use an in-memory
    `Set<String> _shownThisSession`.

- [ ] **Step 2: Run to verify they fail**

  Run: `flutter test test/festive/festive_greeting_test.dart` — FAIL.

- [ ] **Step 3: Implement `FestiveGreeting.maybeShow`**

  Call it from `HomeController.onReady` **after** any existing version/update dialog flow, so the
  greeting never stacks on a force-update dialog.

- [ ] **Step 4: Run to verify they pass** — PASS.

- [ ] **Step 5: Commit**

  ```bash
  git add lib/base/festive/festive_greeting.dart lib/app/modules/home test/festive/festive_greeting_test.dart
  git commit -m "feat(festive): once-per-holiday greeting popup"
  ```

### Task 7: Release gate

**Files:**
- Modify: `docs/festive-events-remote-config.md` (add a "Release checklist" section)

- [ ] **Step 1: Add the release checklist to the doc**

  - Every holiday alias in `AndroidManifest.xml` references its own `@mipmap/ic_launcher_<key>`,
    not `@mipmap/ic_launcher`. Check with:

    ```bash
    grep -A4 "activity-alias" android/app/src/main/AndroidManifest.xml | grep 'android:icon'
    ```

    Expected: six lines, and only `LauncherDefault` uses `@mipmap/ic_launcher`.
  - If a holiday's art is missing, **remove that alias and its key from `FestiveIconKey.all` and
    `aliasByKey`** rather than shipping a placeholder.
  - The Task 4 device checklist results are recorded.
  - `festive_events` in prod Remote Config is set with Imlek 2027 (2027-02-06) before the rollout
    reaches users.

- [ ] **Step 2: Run the full verification**

  Run: `flutter test && flutter analyze` — all PASS, no new issues.

- [ ] **Step 3: Commit**

  ```bash
  git add docs/festive-events-remote-config.md
  git commit -m "docs(festive): release checklist for holiday icons"
  ```
