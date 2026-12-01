# جوّالي — Jawwali Kids

A pretend phone for children aged 2–5, in Arabic (RTL). The child plays inside one
app that looks like a phone of their own. Nothing real can happen: the app has no
call, SMS, contacts, storage or package-query capability. Its only permission is
the microphone, so the parent can record their voice.

## Run

Flutter is at `~/development/flutter` (not on PATH by default):

```bash
export PATH=$HOME/development/flutter/bin:$PATH
flutter run -d chrome        # quick UI iteration; pinning + recording are stubbed
flutter run                  # on a connected Android phone (the real target)
```

## What's where

| File | What |
|---|---|
| `lib/child/child_home.dart` | 12-tile, 2-page home grid; long-press to drag, layout saved |
| `lib/child/activities.dart` | Letters (28, spoken), numbers 1–10 (stars), colours (note + name) |
| `lib/child/call.dart` | Contact picker → rings → plays the parent's recording |
| `lib/child/goodbye.dart` | Timer-end screen; the parent gate sits behind it |
| `lib/parent/pin_guide.dart` | Screen-pinning onboarding with animated mock-ups and a live test |
| `lib/parent/contacts_screen.dart` | Record up to 6 contacts, 10 s each |
| `lib/session.dart` | Timer; `startLockTask` at the start, `stopLockTask` at the end |
| `lib/art.dart` | All icons and faces, drawn in code (original art, no assets) |
| `lib/platform/` | Device interface: Android channel and browser stub |
| `android/.../MainActivity.kt` | The only Kotlin: pinning, recorder, player, Arabic TTS, tones |

## Deliberately not built

- No reading installed apps (`PackageManager`, `QUERY_ALL_PACKAGES`). The only
  `<queries>` entry is the TTS service intent, which Android 11+ needs to reach
  the speech engine.
- No real third-party app icons, and nothing laid out to look like the parent's
  home screen.
