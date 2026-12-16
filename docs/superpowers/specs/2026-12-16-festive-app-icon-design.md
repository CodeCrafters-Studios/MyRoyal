# Festive App Icon & In-App Theme — Design

Date: 2026-12-16 · Status: approved approach, design under review (builder check done)

## Intent

During big Indonesian holidays (Tahun Baru, Imlek, Idul Fitri, HUT RI 17 Agustus, Natal),
MyRoyal should look festive, the way Gojek and Tokopedia do: the launcher icon changes, and the
app itself gets holiday dressing. The team turns this on and off from the server. Users never
have to install an update or get sent to the Play Store for it.

## Goals

- **Android launcher icon** switches to one of a fixed set of holiday icons that ship in the next
  release, on a schedule set in Firebase Remote Config.
- **In-app festive theme** (Home header, splash, greeting popup) uses images and colors loaded from
  the server, so brand-new artwork can go out at any time with no release.
- The schedule is date-based. Idul Fitri moving each year is handled by editing dates in
  Remote Config, not by code.
- One kill switch reverts everything to the normal look.

## Release & timing

- Everything (icon switching, all five holiday icons, in-app theme) ships in **one release**. It is
  not rushed for Natal 2026 or Tahun Baru 2027.
- The first live holiday is **Imlek (6 Feb 2027)**. The release must be on the Play Store and
  rolled out early enough before then for users to update.
- **Dependency:** the design team supplies the art for all five holiday icons before the release
  is cut (layers per "Icon resources" below). No placeholder icons ship, because alias names are
  permanent. If a holiday's art isn't ready, that holiday's alias is left out of the release
  entirely and added in a later one.

## Non-goals

- iOS icon switching. It comes later. The Dart side is written platform-agnostic, and iOS is a
  no-op for now.
- Downloading new launcher icons at runtime. Android can't do it. New icon art needs a release.
- Recoloring the whole app. The theme only touches the surfaces listed below.
- Changing the icon while the user hasn't opened the app. Everyone opens MyRoyal at least every
  workday for attendance, so the icon catches up within about a day. A background WorkManager
  job could close that gap later.

## Anti-goals (failure even if it "works")

- The app closes, or the user's home-screen shortcut disappears, while they are using the app.
- Holiday artwork makes the Home header text or buttons hard to read.
- A broken image URL or malformed config leaves a blank or broken screen. It must fall back to
  the normal look silently.
- A theme slows down app start. Splash and Home must never wait on a network image.

## Constraints (from the codebase)

- Remote Config is already set up (`lib/base/initialization/firebase_remote_config.dart`). It has
  a 1h minimum fetch interval and a realtime `onConfigUpdated` listener, and it is registered as a
  GetX service in `app_setup.dart`. The unused `showEvent` key is replaced by the new key below.
- `MainActivity` (`android/app/src/main/kotlin/com/myroyal/MainActivity.kt`) is currently the
  `MAIN`/`LAUNCHER` activity. The home-screen widget launches it by class
  (`AttendanceGlanceWidget.kt` → `actionStartActivity<MainActivity>`). Push notifications also
  open it.
- There are two flavors, `prod` and `dev`. Each has its own launcher icon resources in
  `src/prod/res` and `src/dev/res`.
- Packages already in the app: `cached_network_image`, `lottie`, `hive_flutter` (local storage),
  `get`.
- Home header: `HomeView._buildHeader` (`primary`→`primary2` gradient). Splash: the Flutter
  `SplashView` (not the native launch screen). Greeting popup: `AppDialog.showEventDialog(imageUrl:)`
  already exists.

## Approaches considered

**Icon switching mechanism**
- **A. Our own `activity-alias` per icon plus a small Kotlin switch over a MethodChannel —
  chosen.** About 50 lines, no third-party dependency, and full control over when the switch
  happens.
- B. A pub.dev plugin (`dynamic_icon_plus` and similar). Less code, but thinly maintained, and some
  switch while the app is open, which can close it.

**When the icon is applied**
- **Store the wanted icon. Apply it when the app goes to the background — chosen.** Switching while
  the app is open can close it or drop the shortcut on some launchers.
- Switch immediately. Rejected because of the anti-goal above.

**Who decides which holiday is active**
- **A dated schedule in one Remote Config JSON key, plus a manual override — chosen.** It works
  offline from cached config, and no one has to flip a switch at midnight.
- A single "active holiday" key flipped by hand. Rejected: easy to forget, and it depends on timing.

**In-app theme**
- **Server-supplied image URLs, Lottie, and an accent color, cached on the device — chosen.** New
  designs can go out at any time.
- Theme packs built into the app. Rejected: new designs need a release.
- Server-driven layout. Rejected: far more than holiday dressing needs.

## Design

### 1. Remote Config schema

New key `festive_events` (JSON string). Example:

```json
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
        "headerImageUrl": "https://…/lebaran_header.webp",
        "headerLottieUrl": "https://…/ketupat.json",
        "splashImageUrl": "https://…/lebaran_splash.webp",
        "accentColor": "#0B6E4F",
        "greeting": { "imageUrl": "https://…/lebaran_greeting.webp" }
      }
    }
  ]
}
```

Rules:
- `start` and `end` are inclusive calendar dates, compared against the **device's local date**.
- `iconSwitch` (optional object, *builder-check call*): `{"enabled": true, "blockedManufacturers": ["xiaomi"]}`.
  - `enabled: false` stops icon switching only (the theme stays) and reverts to the default alias
    the next time the app goes to the background.
  - `blockedManufacturers` (matched case-insensitively against `Build.MANUFACTURER`) does the same
    for specific brands.
  - Reason: some launchers delete the user's placed home-screen icon when the active alias is
    disabled. This lets the team turn icons off for a problem brand without a release.
- `override`:
  - `null` → follow the schedule.
  - `"default"` → kill switch: normal icon, no theme.
  - An event `id` → force that event on now, ignoring its dates.
- If more than one event matches today, the **first in the list wins**. The team orders the list.
- `icon` must be one of the bundled keys: `default`, `tahun_baru`, `imlek`, `lebaran`, `hut_ri`,
  `natal`. An unknown or missing key means the default icon. That lets a future config name an
  icon that older app versions don't have.
- An event may have `icon` only, `theme` only, or both. A theme-only event (a company
  anniversary, say) needs no release at all.
- Every `theme` field is optional. Each surface falls back to its normal look on its own.
- If the JSON is malformed, or `version` is higher than the app understands → treat it as
  "no event" and log it.

**Flavors (*builder-check call*):** `dev` and `prod` share one Firebase project (single
`android/app/google-services.json`), so the `dev` flavor reads `festive_events_dev` instead of
`festive_events`. Testers can try an event on dev without it going live in prod.

### 2. Dart side

- **`FestiveEventService`** (GetX service, registered next to the Remote Config service):
  - Parses `festive_events` and resolves the active event for today.
  - Exposes it as a reactive value.
  - Re-resolves on app start, on `onConfigUpdated`, and when the app comes back to the foreground
    on a different day.
- **`AppIconSwitcher`** (a small class behind a MethodChannel `myroyal/app_icon`):
  - Calls `setDesiredIcon(key)` whenever the active event changes.
  - On iOS and other platforms it does nothing.
- **Pure resolution logic** — a function `(config, today) → activeEvent?`. It is unit-tested for:
  date edges, overlap order, override, unknown icon key, and malformed JSON.

### 3. Android side

**Manifest**
- Move the `MAIN`/`LAUNCHER` intent-filter off `MainActivity` onto one `activity-alias` per icon.
  All aliases target `.MainActivity`:
  - `.LauncherDefault` — `enabled="true"`.
  - `.LauncherTahunBaru`, `.LauncherImlek`, `.LauncherLebaran`, `.LauncherHutRi`,
    `.LauncherNatal` — each `enabled="false"`.
- The `com.google.firebase.MESSAGING_EVENT` action currently in the launcher filter stays on
  `MainActivity` in its own intent-filter, so push behavior is unchanged (*builder-check call*).
- `MainActivity` stays exported, so the widget and push notifications keep working unchanged.
- **Alias names are permanent once shipped.** Renaming or removing one breaks users' shortcuts.
  New holidays are added as new aliases.

**`MainActivity`**
- Handles `setDesiredIcon`: it saves the wanted alias in SharedPreferences.
- In `onStop` (when not finishing for a configuration change): if the wanted alias differs from
  the one enabled, it enables the wanted alias, then disables the others. Both calls use
  `PackageManager.DONT_KILL_APP`.

**Icon resources**
- Holiday icons go in `src/main/res/mipmap-*` as adaptive icons (`ic_launcher_<key>`): foreground,
  background and a monochrome layer for Android 13 themed icons, plus legacy PNGs (minSdk 25).
- The `dev` flavor keeps its own default icon. Holiday aliases use the same holiday art in both
  flavors.

### 4. In-app theme surfaces

**Home header (`HomeView._buildHeader`)**
- When the event has `headerImageUrl`, draw it as a cover image over the existing gradient, with a
  dark scrim so the greeting and icons stay readable. The gradient shows while the image loads, or
  if it fails.
- An optional Lottie from `headerLottieUrl` plays once, on top and decorative only.
- `accentColor` only tints header accents (for example the notification badge background). It
  never touches body text.

**Splash (`SplashView`)**
- If `splashImageUrl` is **already cached**, show it in place of `img_bg_page.png`.
- Never wait on the network here. If it isn't cached, use the normal splash this time.

**Greeting popup**
- Shown once per event `id` on the first Home visit, via `showEventDialog(imageUrl:)`.
- "Already shown" is stored in Hive.

**Pre-caching**
- When an event becomes active (or starts within 3 days), pre-cache its images and Lottie in the
  background, so the next launch has them.

## Image guidance for designers

| Asset | Format | Aspect | Max size |
|---|---|---|---|
| Header | WebP | ~1080×360 (3:1) | 150 KB |
| Splash | WebP | portrait 1080×1920 | 300 KB |
| Greeting | WebP | ~4:5 | 200 KB |
| Lottie | — | — | 150 KB |

## Left to the builder

- Exact widget structure, the scrim opacity, and the Lottie placement in the header.
- How the "different day on resume" check is wired (app lifecycle observer vs. existing hooks).
- Test devices for the icon switch. Cover at least Samsung One UI, Xiaomi HyperOS/MIUI, and
  Oppo ColorOS. Also cover the **update path** from the current release, where the launcher entry
  moves from `MainActivity` to `.LauncherDefault`.
