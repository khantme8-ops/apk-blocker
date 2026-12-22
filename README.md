# APK Blocker & Usage Tracker

Flutter Android app that tracks per-app screen time, shows daily/weekly reports,
lets you set a daily limit per app, and locks the app when the limit is reached.

## Features

- **Usage tracking** — reads Android `UsageStatsManager` for the last 7 days.
- **Daily / Weekly report** — today's total, weekly total, top app, 7-day bar chart,
  ranked app list with progress bars.
- **Per-app daily limits** — pick any installed app, choose 15m–4h presets.
- **Blocking** — an AccessibilityService watches the foreground app; when its
  today usage reaches the limit, a full-screen lock screen is shown instead.
- **Design** — white background with a light-blue (sky) accent scheme.
- **Icons** — real brand SVG icons (Simple Icons, official brand colours) bundled
  in `assets/icons/`, with the app's own launcher icon as fallback.

## Permissions the user must grant

1. **Usage access** — Settings → Special app access → Usage access → APK Blocker.
2. **Display over other apps** — for the lock screen.
3. **Accessibility service** — Settings → Accessibility → APK Blocker → On.

## Build

```bash
python3 tool/fetch_icons.py
flutter pub get
flutter build apk --release
```

The APK is written to `build/app/outputs/flutter-apk/app-release.apk`.

A GitHub Actions workflow (`.github/workflows/build-apk.yml`) builds the APK on
every push, uploads it as an artifact and publishes it to a GitHub Release.
