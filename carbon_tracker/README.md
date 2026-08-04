# Carbon Tracker

A Flutter + Firebase personal carbon-footprint assistant. Track
daily transport, food, energy, and flight emissions. Get
personalised tips from an LLM-backed AI Coach. Built with
`fl_chart`, `firebase_auth`, `cloud_firestore`, and the
free Groq API for the chat backend.

## Features

- **Daily Log** with a category-driven transport picker
  (Two-Wheelers, Cars, Public Transport, Local Transport).
  Each car has 4 sub-modes (Petrol AC Off, Petrol AC On, Hybrid,
  Electric) and the carbon footprint is divided among
  passengers.
- **Extra Inputs** for monthly home energy (electricity + gas)
  and occasional flights.
- **Achievements** that unlock automatically: first daily log,
  7-day and 30-day streaks, and the Eco Hero badge for 14
  consecutive low-carbon days.
- **Progress Charts** on the Progress tab: daily line chart
  (7 days), weekly bar chart (4 weeks), monthly area chart
  (12 months). Each section shows an average kg CO₂ and a trend
  pill (going up / down / steady).
- **AI Coach tab** with two-layer replies: live Groq API calls
  with the user's last 14 days of logs as context, falling
  back to a local rule engine if Groq is unreachable.

## Project structure

```
lib/
  config/groq_key.dart         # Groq API key (embedded in APK)
  models/                      # DailyLog, AppState, Achievement, etc.
  services/
    auth_service.dart          # Firebase Auth + profile sync
    chat_service.dart          # AI Coach orchestrator (calls Groq)
    groq_client.dart           # Groq Chat Completions HTTP client
  screens/                     # MainShell + tabs
  widgets/                     # app_logo, app_badge, animations
  main.dart                    # MultiProvider tree
android/                       # Android shell + launcher icons
ios/                           # iOS shell (not configured)
functions/                     # (legacy, no longer used)
assets/
  images/app_badge.png         # App icon + splash artwork
docs/superpowers/
  specs/                       # Design specs (subprojects 1-6)
  plans/                       # Implementation plans
test/                          # 124 passing tests
```

## Setup (after cloning)

```bash
flutter --version                # requires 3.44 or later
flutter pub get
```

The repo ships with the Firebase config bundled for the shared
project `carbon-tracker-43771`. You only need to do the
following if you fork for a new client:

1. Delete `android/app/google-services.json` (it points at the
   shared project).
2. Run `flutterfire configure` against the new Firebase project
   to regenerate the file.

The Groq key in `lib/config/groq_key.dart` is also pre-populated
because the shared project's account already grants access.
Rotate it via the Groq dashboard if needed and update the
`groqApiKey` constant on line 5.

Then build:

```bash
flutter run                         # debug on a connected device
flutter build apk --release         # release APK
                                  # at build/app/outputs/flutter-apk/app-release.apk
```

### Firebase project

The app talks to a single Firebase project: `carbon-tracker-43771`.
Access is shared via the Firebase Console (Users and permissions).
The current contract:

| Role | Can read | Can write |
|---|---|---|
| Owner | yes | yes |
| Viewer | yes | no |
| Editor | yes | yes |

Auth users created against this project keep working across all
installs.

## Running the tests

```bash
flutter test                       # all 124 tests
flutter analyze                    # zero warnings expected
```

## Tech stack

- Flutter 3.44+ / Dart 3.x
- `cloud_firestore`, `firebase_auth`, `google_sign_in` for auth
  and persistence
- `fl_chart` for the Progress tab charts
- `http` (no SDK) for the Groq Chat Completions client
- `flutter_launcher_icons` (dev dep) for the Android icon set

## License

MIT — see [LICENSE](LICENSE).
