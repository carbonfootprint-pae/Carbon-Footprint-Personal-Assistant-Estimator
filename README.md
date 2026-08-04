# Carbon Tracker

A personal carbon-footprint assistant. Track daily transport,
food, and energy emissions, and get personalised tips from an
LLM-backed AI Coach.

## Repository layout

```
.
├── carbon_tracker/                # Flutter app source + tests
│   ├── lib/                        # Dart code (UI, services, models)
│   ├── android/                    # Android shell + launcher icon
│   ├── ios/                        # iOS shell (not configured)
│   ├── assets/                     # App badge image, future assets
│   ├── docs/superpowers/           # Design specs + implementation plans
│   ├── test/                       # 124 unit + widget tests
│   ├── pubspec.yaml                # Flutter 3.44+ / Dart 3.x
│   ├── README.md                   # Full project README — read this
│   └── SETUP_FIREBASE.md           # Backend configuration
├── Carbon Footprint TW.docx        # Initial project write-up
├── FYP Prop Final.pdf              # Final-year project proposal
└── FYP Logo FINAL.png              # Project logo artwork
```

## What this is

A real Android app, built end-to-end in Flutter. The user-facing
features:

- **Daily Log** with a category-driven transport picker. Cars have
  4 sub-modes (Petrol AC Off, Petrol AC On, Hybrid, Electric).
  Carbon footprint is divided among passengers.
- **Extra Inputs** for monthly home energy (electricity + gas)
  and occasional flights.
- **Achievements** that unlock automatically: first daily log,
  7- and 30-day streaks, the Eco Hero badge for 14 consecutive
  low-carbon days.
- **Progress Charts**: daily line (7 days), weekly bar (4 weeks),
  monthly area (12 months). Each panel shows an average kg CO₂
  and a trend pill ("going up / down / steady").
- **AI Coach tab** with Groq-API-powered replies that use your
  last 14 days of logs as context. Falls back to a local rule
  engine if the API is unreachable.

The Flutter app under `carbon_tracker/` is the deliverable.

## Backend

Firebase project: **`carbon-tracker-43771`**. Shared between the
project owner and the client (Viewer access on the console).

| Service | Used for |
|---|---|
| Firebase Auth | Google + email/password sign-in, email verification |
| Cloud Firestore | Daily logs, chat messages, achievements, user profile |
| Groq API | Free-tier LLM for the AI Coach chat |

The Flutter app under `carbon_tracker/` ships with its
`android/app/google-services.json` already in place — clone,
`flutter pub get`, `flutter run`. No Firebase setup step needed.

## Status

124 tests passing. Zero analyzer warnings. Release APK builds
cleanly (~54 MB). Last verified against Flutter 3.44.2 stable,
Dart 3.x, Android Gradle Plugin (see SETUP_FIREBASE.md for the
current migration warning).

Sub-projects documented in `carbon_tracker/docs/superpowers/specs/`
but not yet built:

- `dailyLogs` subcollection for cross-user analytics
- Cloud Functions for carbon calculation + achievement generation
- FCM for daily reminders, achievement alerts, weekly summaries
- Firebase Storage for profile pictures

These are deferred. The specs are there as a roadmap.

## License

MIT.
