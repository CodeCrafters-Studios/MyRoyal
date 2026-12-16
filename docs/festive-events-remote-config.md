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
| `splashImageUrl` | Splash background, only once the image has been downloaded. |
| `accentColor` | `#RRGGBB`. Tints the notification badge on Home. |
| `greeting.imageUrl` | Popup shown once per event, on the first Home visit. |

## Bundled icons

`default`, `tahun_baru`, `imlek`, `lebaran`, `hut_ri`, `natal`.

**A new icon needs an app release.** A new theme does not: change the URLs at any time.

## When changes reach phones

- Config is fetched at app start (at most once an hour), and realtime updates arrive while the
  app is open.
- The launcher icon changes **the next time the user leaves the app**.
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
