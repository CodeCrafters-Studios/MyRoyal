# Attendance Home Widget User Guide

The MyRoyal Attendance Home Widget gives you a quick view of your attendance
status from your Android home screen. It can also open the Attendance screen
with the relevant action ready to continue.

## Availability

The widget is currently available on **Android**. The iOS WidgetKit extension
is not included yet, so the widget cannot currently be added on iPhone or iPad.

## Add the widget to your Android home screen

The exact steps can vary slightly by phone and launcher:

1. Install or update MyRoyal to a build that includes the Attendance Home
   Widget, and sign in to MyRoyal at least once.
2. Touch and hold an empty area of the home screen.
3. Choose **Widgets**.
4. Find **MyRoyal** or **Kehadiran** in the widget list.
5. Touch and hold the Attendance widget, then drag it to the home screen.
   The widget is designed for about **4 × 2 home-screen cells**; some launchers
   let you resize it.

If the widget is not listed, check that the installed MyRoyal version includes
the feature, then try reopening the app or restarting the launcher.

## Use the widget

The widget shows the latest attendance information MyRoyal has saved:

- **Before check-in:** tap **Check In**.
- **While working:** see your check-in time and a running work timer. Tap
  **Take a Break** or **Check Out** as appropriate.
- **During a break:** see the break countdown. When the break is nearly over,
  **End Break** appears.
- **After check-out:** see the day's check-in, check-out, work duration, and
  break summary. There are no attendance action buttons in this state.
- **Signed out or no saved data:** tap the widget to open MyRoyal, sign in, and
  load your attendance.
- **Out-of-date data:** the widget dims the saved status, shows a prompt to tap
  and refresh, and hides attendance action buttons.

Tapping a widget action opens MyRoyal on the Attendance screen. The action is
then handled by the app's normal flow: it checks your current attendance
status and location and shows the normal confirmation flow. Check-in and
check-out still require the selfie/face validation used by the app. A tap does
not submit attendance directly from the widget.

## How it works

1. MyRoyal fetches and confirms your attendance with the service.
2. The app saves a small display-only snapshot for the widget and asks Android
   to refresh it.
3. Android displays that saved snapshot on the home screen. Timers can advance
   on the widget without continuously running the app.
4. When you tap an action, Android opens MyRoyal. The app performs its usual
   checks and submits the action through the existing attendance flow.

The widget does not call the attendance service, collect GPS in the background,
or store your sign-in token. The map is an image captured in the app; the
location dot and inside/outside indicator are based on the app's latest
foreground location fix.

## Important limitations

- **It is a companion display, not a standalone attendance tool.** MyRoyal
  must open to validate and perform an action. A working connection and the
  app's normal permissions/checks may be needed.
- **The display is not guaranteed to be current.** It reflects the last
  backend-confirmed data written by MyRoyal. It becomes stale when the record
  is for an earlier day or the last sync is more than **12 hours** old. Open
  MyRoyal to refresh it; actions are hidden while stale.
- **Location is not tracked in the background.** The map and location indicator
  reflect information collected while the app is in use. The location label
  is shown with its fix time; the inside/outside indicator is only shown while
  that fix is less than **15 minutes** old. Location is display-only, and the
  app checks location again when you perform an action.
- **Some refreshes can be delayed by Android or the phone's launcher/battery
  management.** If the information looks old, open MyRoyal and allow it to
  finish loading the Attendance screen.
- **The widget is not currently available on iOS.**

To remove it, touch and hold the widget on your home screen and choose the
launcher option to remove it. Removing the widget does not delete your
attendance records or sign you out.
