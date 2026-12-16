# Single Splash Screen — Short Design

Date: 2026-12-16 · Status: approved in conversation

## Intent

MyRoyal shows two splash screens in a row:
1. Android's own launch screen, which shows the launcher icon. Since the festive work, that is
   the holiday icon.
2. The Flutter `SplashView`: a fixed Royal Corp logo, an 800 ms wait, then a jump to Home or
   Login.

Keep only the first, so holidays show at launch and startup feels faster.

## Goals

- **Returning user:** launch screen → Home. **Logged out:** launch screen → Login.
  **First run:** launch screen → Welcome.
- No logo-only screen and no artificial wait.
- The first frame Flutter draws is the real destination.

## Non-goals and anti-goals

- **Non-goal:** iOS launch screen changes.
- **Non-goal:** a holiday icon at launch on Android 7–11. There is no system launch screen there,
  so it's impossible.
- **Anti-goal:** losing the production emulator block, or the app-open count that drives the
  in-app review prompt.
- **Anti-goal:** a blank or white flash between the launch screen and the first screen.

## Approaches

**Chosen:** decide the start route in `setupAndRunApp` before `runApp`. Flutter keeps Android's
launch screen until its first frame, so it covers the decision, and `GetMaterialApp.initialRoute`
becomes that route.
- **Rejected:** holding the launch screen with `deferFirstFrame` while `SplashView` decides. It is
  more moving parts for the same result.
- **Rejected:** the androidx SplashScreen compat library. On Android 12+ it would pin a fixed icon
  in the theme and lose the dynamic one.

## Design

- **`chooseStartRoute({isProduction, isPhysicalDevice, savedRoute})`**, a pure function:
  - production on an emulator → `Routes.SPLASH` (Welcome + the existing blocking dialog)
  - otherwise → `savedRoute` from `InitialRouteImpl.route`: SPLASH on first run, else LOGIN or
    BOTTOMNAVBAR
- **`setupAndRunApp`** computes the route after `configureApp`, increments the app-open count
  (moved from `SplashController`), and passes the route to `GetMaterialApp.initialRoute`.
- **`SplashView` / `SplashController`** become the Welcome screen only:
  - kept: the production emulator dialog, the background (festive splash image if cached), logo,
    "Lanjut", and the copyright and version text
  - removed: the logo-only `isLoading` state, the 800 ms wait, and `checkRoutes()`
- **Android 7–11:** `drawable-v21/launch_background.xml` gets the normal launcher icon centred on
  the background colour. A new `drawable-v31/launch_background.xml` keeps today's plain
  background, so Android 12+ is untouched.
- **Docs:** `docs/festive-events-remote-config.md` notes that `splashImageUrl` now shows only on
  the first-run Welcome screen.
