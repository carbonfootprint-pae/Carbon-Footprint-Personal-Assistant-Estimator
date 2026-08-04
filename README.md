# Carbon Footprint Personal Assistant Estimator

A Flutter application for recording everyday activities, estimating their
carbon impact, following progress over time, and receiving practical reduction
advice. The app uses Firebase for accounts and cloud persistence. Its AI coach
works offline with built-in recommendations and can optionally use Groq for
more conversational responses.

The Flutter project is in [`carbon_tracker/`](carbon_tracker/).

## What the app does

- Creates accounts with email/password or Google Sign-In and supports email
  verification.
- Records daily transport, diet, plastic use, and completed sustainability
  habits.
- Records household electricity, gas, and flights.
- Calculates estimated emissions in kilograms of CO2 from the user's inputs.
- Shows daily, weekly, and monthly charts, category breakdowns, averages,
  trends, streaks, and achievements.
- Generates recommendations from the user's recent activity.
- Provides an AI Coach that uses up to 14 days of recent data as context.
- Keeps the core coaching experience available when Groq is not configured or
  the network is unavailable.

Carbon results are estimates for awareness and comparison. They should not be
treated as audited environmental reports.

## Architecture

```text
Flutter screens and widgets
        |
        +-- Provider / AppState ---- local calculations and UI state
        |
        +-- AuthService ------------ Firebase Authentication
        |
        +-- Cloud Firestore -------- profiles, logs, energy, flights, chat
        |
        +-- ChatService
              +-- Groq API (optional)
              +-- local coaching engine (automatic fallback)
```

The mobile client performs the carbon calculations. Firebase is the backend
for identity and synchronized user data; no custom application server or Cloud
Function is required by the current implementation.

## Technology

- Flutter 3.44 or newer and Dart 3.5 or newer
- Provider for state management
- Firebase Authentication and Cloud Firestore
- Google Sign-In
- `fl_chart` for progress visualizations
- Groq Chat Completions over HTTP (optional)

## Quick start

### 1. Install prerequisites

Install Flutter, Android Studio or the Android SDK, and an Android emulator or
physical device. Then confirm the environment:

```bash
flutter doctor
```

### 2. Get dependencies

Run commands from the Flutter project directory:

```bash
cd carbon_tracker
flutter pub get
```

### 3. Choose Firebase configuration

The repository includes Android configuration for the existing Firebase
project `carbon-tracker-43771`. If you have access to that project, you can run
the Android app immediately.

For your own backend, create a Firebase project and follow
[`carbon_tracker/SETUP_FIREBASE.md`](carbon_tracker/SETUP_FIREBASE.md). In
summary, enable Email/Password and Google authentication, create Firestore,
run `flutterfire configure`, and deploy the included rules:

```bash
firebase deploy --only firestore:rules
```

Only Android is configured in the committed `firebase_options.dart`. Run
`flutterfire configure` before using iOS, macOS, web, Windows, or Linux.

### 4. Run the app

The AI Coach works without an external AI key by using its local coaching
engine:

```bash
flutter run
```

To enable live Groq replies, obtain a key from Groq and provide it at build or
run time:

```bash
flutter run --dart-define=GROQ_API_KEY=your_key_here
```

For a release APK:

```bash
flutter build apk --release --dart-define=GROQ_API_KEY=your_key_here
```

The APK is written to
`build/app/outputs/flutter-apk/app-release.apk`.

`--dart-define` prevents a key from being committed, but the value can still be
extracted from a distributed client application. For a public production app,
proxy AI requests through a trusted backend and keep the provider key there.

## Backend and data model

Firebase Authentication is the source of user identity. Firestore rules check
the authenticated UID so users can only access their own records.

```text
users/{uid}                         profile and onboarding fields
users/{uid}/logs/{yyyy-mm-dd}       daily activity logs
users/{uid}/energy/main             household energy values
users/{uid}/flights/{flightId}      flight entries
users/{uid}/chatMessages/{id}       AI Coach history
users/{uid}/carbonScores/{period}   calculated summary snapshots
dailyLogs/{uid-yyyy-mm-dd}          transitional daily-log mirror
```

The UI updates in memory first and treats network writes as best-effort. Data
loads again after sign-in. The top-level `dailyLogs` collection mirrors daily
entries for a planned schema migration; the existing user subcollection still
drives most screens.

The AI flow sends recent chat history and a compact summary of the user's last
14 days to Groq when configured. If the request fails, times out, or has no key,
the built-in rule engine returns transport, food, energy, flight, or
personalized reduction guidance instead.

## Firebase checklist

1. Create a Firebase project.
2. Register the required Flutter platforms.
3. Enable Email/Password and Google providers in Authentication.
4. Add Android SHA-1 and SHA-256 fingerprints for Google Sign-In.
5. Create a Cloud Firestore database.
6. Run `flutterfire configure` from `carbon_tracker/`.
7. Deploy `firestore.rules` with the Firebase CLI.
8. Add your Android package name to the Firebase app configuration if it was
   changed from `com.example.carbon_tracker`.

## Development checks

```bash
cd carbon_tracker
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

The repository contains unit and widget coverage for calculations, state,
authentication behavior, persistence, navigation, animations, and the AI
fallback.

## Project layout

```text
carbon_tracker/
  lib/
    models/       data objects, calculations, and application state
    screens/      authentication, onboarding, dashboard, logging, and progress
    services/     Firebase authentication, persistence, and AI coaching
    widgets/      reusable UI, charts, transitions, logo, and badge
  test/           unit and widget tests
  android/        configured Android application
  ios/            iOS host project; Firebase setup required
  firestore.rules
  firebase.json
  pubspec.yaml
```

## Troubleshooting

- If the setup screen appears, Firebase initialization failed. Re-run
  `flutterfire configure` for the platform being used.
- If Google Sign-In reports developer error 10, verify the Android package
  name and add the signing certificate SHA-1/SHA-256 values in Firebase.
- If authentication succeeds but data does not save, deploy the included
  Firestore rules and inspect the Flutter console for permission errors.
- If Groq replies are unavailable, confirm `GROQ_API_KEY` was supplied. The
  local coach should continue working without it.
- If packages are stale, run `flutter clean`, then `flutter pub get`.

## License

MIT. See [`LICENSE`](LICENSE).
