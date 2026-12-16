# Festive events — Remote Config guide

How to schedule holiday icons and the in-app festive theme without an app update.
Design: `docs/superpowers/specs/2026-12-16-festive-app-icon-design.md`.

## Keys

| Key | Read by |
|---|---|
| `festive_events` | Production builds (`main.dart`) |
| `festive_events_dev` | Dev builds (`main_dev.dart`) |

Both builds use the same Firebase project, so try things on `festive_events_dev` first.
Each value is a JSON string. An empty or broken value means "no holiday".

## Schema (version 1)

```json
{
  "version": 1,
  "override": null,
  "iconSwitch": { "enabled": true, "blockedManufacturers": [] },
  "events": [
    {
      "id": "imlek_2027",
      "icon": "imlek",
      "start": "2027-02-06",
      "end": "2027-02-08",
      "theme": {
        "headerImageUrl": "https://…/imlek_header.webp",
        "headerLottieUrl": "https://…/lantern.json",
        "splashImageUrl": "https://…/imlek_splash.webp",
        "accentColor": "#C8102E",
        "greeting": { "imageUrl": "https://…/imlek_greeting.webp" }
      }
    }
  ]
}
```

**Top-level fields**

| Field | Meaning |
|---|---|
| `version` | Must be `1`. Apps ignore a higher version. |
| `override` | `null` follows the dates. `"default"` turns everything off. An event `id` forces that event on now. |
| `iconSwitch.enabled` | `false` keeps the normal launcher icon for everyone. The theme still shows. |
| `iconSwitch.blockedManufacturers` | Brands that keep the normal icon, for example `["xiaomi"]`. Case doesn't matter. |
| `events` | Holidays. If two overlap, the **first in the list wins**. |

**Event fields**

| Field | Meaning |
|---|---|
| `id` | Unique per holiday *and year* (`lebaran_2027`). The greeting popup shows once per `id`. |
| `icon` | One of the bundled icons below. Leave it out for a theme-only event. An unknown value shows the normal icon. |
| `start` / `end` | `yyyy-MM-dd`, inclusive, on the phone's own date. |
| `theme` | Optional. Every field inside it is optional. |

**Theme fields**

| Field | Where it shows |
|---|---|
| `headerImageUrl` | Home header background, behind a dark overlay. |
| `headerLottieUrl` | Home header animation, plays once. |
| `splashImageUrl` | Background of the first-run Welcome screen, only once the image has been downloaded. Returning users skip straight from Android's launch screen (which shows the holiday app icon) to Home or Login, so they never see it. |
| `accentColor` | `#RRGGBB`. Tints the notification badge on Home. |
| `greeting.imageUrl` | Popup shown once per event, on the first Home visit. |

## Bundled icons

`default`, `tahun_baru`, `imlek`, `lebaran`, `hut_ri`, `natal`.

**A new icon needs an app release.** A new theme does not: change the URLs at any time.

## When changes reach phones

- Config is fetched at app start (at most once an hour), and realtime updates arrive while the
  app is open.
- The launcher icon changes **the next time the user leaves the app from Home** (the Beranda tab with no popup open) or from splash/login. Switching restarts the app from splash on the next tap, so it never happens when the user leaves mid-task from another screen, or while a camera/picker is open.
- Theme images are downloaded up to 3 days before `start`. On the very first launch of a holiday,
  the splash may still show the normal background.

## Recipes

| Goal | Change |
|---|---|
| Turn everything off now | `"override": "default"` |
| Icons off for Xiaomi only | `"iconSwitch": {"enabled": true, "blockedManufacturers": ["xiaomi"]}` |
| Icons off for everyone, keep the theme | `"iconSwitch": {"enabled": false}` |
| Test Imlek on dev today | In `festive_events_dev`: `"override": "imlek_2027"` |
| Company anniversary, theme only | Add an event with no `icon` |

## Image sizes

| Asset | Format | Aspect | Max size |
|---|---|---|---|
| Header | WebP | ~1080×360 (3:1) | 150 KB |
| Splash | WebP | portrait 1080×1920 | 300 KB |
| Greeting | WebP | ~4:5 | 200 KB |
| Lottie | JSON | — | 150 KB |

## Release checklist (before each release that adds or changes icons)

1. **Every holiday launcher entry uses its own art.**

   ```bash
   grep -B1 -A6 "<activity-alias" android/app/src/main/AndroidManifest.xml | grep -E 'android:name|android:icon='
   ```

   Only `.LauncherDefault` may use `@mipmap/ic_launcher`. Each other entry must use
   `@mipmap/ic_launcher_<key>`.

   **If a holiday's art isn't ready, remove that entry before release.** Delete its
   `<activity-alias>`, its line in `aliasByKey` (`AppIconController.kt`), and its key in
   `FestiveIconKey.all` (`lib/base/festive/festive_config.dart`). Add it back in a later release.
   Never ship a placeholder: entry names are permanent once shipped.

   *Status at 2026-12-16:* Natal and Tahun Baru have art. Imlek, Lebaran and HUT RI are still
   placeholders, so **this gate currently fails**.

2. **Device checks are recorded in the PR.** Run each check on Samsung (One UI), Xiaomi
   (HyperOS/MIUI) and Oppo (ColorOS), using `festive_events_dev` with
   `"override": "<event id>"`:

   | Check | What to do | Expected |
   |---|---|---|
   | S1 | Open the app, then press Home. | The drawer icon switches, and the app isn't killed. Note whether the pinned shortcut was updated, or still opens the app. |
   | S2 | Set `"override": "default"`, then reopen and leave the app. | The icon returns to normal. |
   | P1 | Open the attendance/OCR camera or image picker, then come back. | App state is kept, and the picker result arrives. |
   | U1 | Install the current Play Store build and pin its icon, then install this build over it. | The app shows once in the drawer, and the old pinned shortcut still opens it. |
   | W1 | Tap the attendance home widget, then a push notification. | Both still open the app correctly. |

   If S1 or U1 removes the shortcut on a brand, add that brand to
   `iconSwitch.blockedManufacturers`.

3. **Production config is live before users get the build.** `festive_events` in prod must contain
   Imlek 2027 (`2027-02-06` → `2027-02-08`, `"icon": "imlek"`).
