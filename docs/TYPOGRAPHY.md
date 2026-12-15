# MyRoyal Typography Standard

One font, one scale. Every text style comes from `TS` in
[`lib/base/design/styles.dart`](../lib/base/design/styles.dart).

## Rules

1. **Font:** Montserrat only (set by `AppConfig.fontFamily`). Never set `fontFamily`.
2. **Use a token as-is.** `TS.x.copyWith(...)` may change `color`, `height` or
   `decoration` only — never `fontSize` or `fontWeight`.
3. **No raw `TextStyle(...)`** in feature code.
4. **No token fits?** Add one to `TS` (with a comment) rather than overriding in a view.
5. `test/typography_standard_test.dart` enforces rules 1–3 in CI.

## Scale

| Token | Size / weight | Use for |
|---|---|---|
| `headlineSmall` | 24 / Bold | Page hero, big metric (km, total) |
| `titleLarge` | 20 / Bold | Section hero, summary title |
| `titleMedium` | 16 / Bold | Card title, bottom-sheet / dialog title |
| `titleSmall` | 14 / Bold | List-item title, amounts, values |
| `labelLarge` | 14 / SemiBold | Buttons, row labels |
| `labelMedium` | 12 / SemiBold | Chips, tabs, links, segmented controls |
| `labelSmall` | 11 / SemiBold | Badges, status pills |
| `bodyLarge` | 16 / Medium | Large body (rare) |
| `bodyMedium` | 14 / Medium | Body text, input text |
| `bodySmall` | 12 / Medium | Secondary body |
| `bodySmallMuted` | 12 / Regular, grey | Subtitles, helper text, meta lines |
| `caption` | 10 / SemiBold | Tiny meta (weekday, month abbreviation) |

`headlineLarge/Medium` and `display*` are reserved for splash/onboarding.

## Do / Don't

```dart
// ✅
Text(trip.routeTitle, style: TS.titleMedium)
Text(subtitle, style: TS.bodySmallMuted)
Text(amount, style: TS.titleSmall.copyWith(color: primary))

// ❌
Text(trip.routeTitle, style: TS.titleMedium.copyWith(fontSize: 17.sp))
Text(subtitle, style: TS.bodySmall.copyWith(color: greyText, fontWeight: FontWeight.w400))
Text(x, style: const TextStyle(fontSize: 13))
```

## Migration status

All of `lib/app` follows the standard (migrated 2026-12-15). There is no
exception list — the test fails on any new override.
