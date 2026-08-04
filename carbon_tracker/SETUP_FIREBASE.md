# Firebase Setup Walkthrough

This app is wired to talk to a Firebase project for authentication and
Firestore. Until you run the steps below, the app will launch to a
"Firebase is not configured" screen instead of crashing.

## Prerequisites

- Flutter SDK 3.10 or newer (`flutter --version`)
- A Google account
- 15 minutes

## Steps

### 1. Create a Firebase project

1. Go to https://console.firebase.google.com
2. Click **Add project** → give it a name (e.g. `carbon-tracker-dev`) → continue
3. Disable Google Analytics (optional, you can enable it later) → **Create project**

### 2. Enable Auth providers

1. In the left sidebar, click **Build → Authentication** → **Get started**
2. Click the **Sign-in method** tab
3. Enable **Email/Password** (the first option)
4. Enable **Google** — set the project support email to yours, then save

### 3. Create the Firestore database

1. In the left sidebar, click **Build → Firestore Database** → **Create database**
2. Choose **Production mode** (we'll add security rules before the first user data lands)
3. Pick a region close to your users (e.g. `eur3` for Europe, `asia-south1` for South Asia)
4. Click **Enable**

> Security rules are added in sub-project B (Daily Log v2) before any
> user-written data hits the database.

### 4. Install the FlutterFire CLI

```bash
dart pub global activate flutterfire_cli
```

If `flutterfire` is not on your PATH afterwards, add `~/.pub-cache/bin` (Linux/macOS) or `%USERPROFILE%\.pub-cache\bin` (Windows) to your PATH.

### 5. Configure the Flutter app

From the project root (`D:\Carbon Tracker\carbon_tracker\carbon_tracker`):

```bash
flutterfire configure
```

You'll be prompted to:
1. Select the Firebase project you just created
2. Select the platforms you want to support (Android, iOS, macOS, Web, Windows, Linux)
3. Confirm the overwrite of `lib/firebase_options.dart` and the platform config files

After this command completes:
- `lib/firebase_options.dart` is populated with real config
- `android/app/google-services.json` and/or `ios/Runner/GoogleService-Info.plist` are added (NOT committed; they contain your project ID)
- `android/app/build.gradle` and `android/settings.gradle` are updated to apply the google-services plugin
- `ios/Runner/Info.plist` is updated with the Google Sign-In URL scheme
- `ios/Podfile` is updated to require iOS 13+

### 6. Re-fetch packages and run

```bash
flutter pub get
flutter run
```

### 7. Smoke test the auth flow

1. Tap **Continue with Google** → you should see Google's account chooser
2. After choosing an account, the app should navigate to the MainShell (Dashboard today; Daily Log in sub-project B)
3. Sign out via the drawer → Auth screen
4. Tap **Create Account** with a real email → check your inbox for the verification link
5. Click the verification link → return to the app → tap **I've verified, continue** → MainShell

## What to commit, what to ignore

For the **shared** `carbon-tracker-43771` project, the repo ships
with `android/app/google-services.json` already checked in. Do
**not** commit it if you fork for a new client — instead, run
`flutterfire configure` against the new project.

The `.gitignore` excludes only `GoogleService-Info.plist` (iOS)
for this project. **DO commit** the `lib/firebase_options.dart` that
FlutterFire generates — it contains only public Firebase config
keys, not secrets.

## Troubleshooting

- **"Default app not initialized"** — `Firebase.initializeApp()` was never called or threw. Check the Flutter console logs.
- **Google sign-in shows "API not enabled"** — enable the Google provider in the Firebase Console (step 2).
- **Verification email never arrives** — check spam; also confirm the email address is correct in the Firebase Auth user list.
- **iOS Podfile errors** — run `cd ios && pod install --repo-update && cd ..`.

## Firestore rules — additions for the new `dailyLogs` and `carbonScores` collections

The default subcollection rules from step 4 already cover `users/{uid}` and the legacy `logs`, `flights`, and `energy` subcollections. After sub-project 1 you also need top-level rules for `dailyLogs` and `users/{uid}/carbonScores`. Add these blocks **inside** the existing `match /databases/{database}/documents { ... }` wrapper (paste the whole new ruleset over the existing one — these are the only rules currently in the project).

```firestore
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId} {
      allow create, read, update: if request.auth != null
        && request.auth.uid == userId;
      allow delete: if false;

      match /logs/{date} {
        allow read, write: if request.auth != null
          && request.auth.uid == userId;
      }
      match /flights/{id} {
        allow read, write: if request.auth != null
          && request.auth.uid == userId;
      }
      match /energy/main {
        allow read, write: if request.auth != null
          && request.auth.uid == userId;
      }
      match /carbonScores/{scoreId} {
        allow read, write: if request.auth != null
          && request.auth.uid == userId;
      }
    }

    match /dailyLogs/{logId} {
      allow read: if request.auth != null
        && (resource == null || resource.data.uid == request.auth.uid);
      allow create, update: if request.auth != null
        && request.resource.data.uid == request.auth.uid;
      allow delete: if false;
    }
  }
}
```

## Firestore rules — addition for the new `chatMessages` subcollection

After sub-project 5, add the `chatMessages` rule block inside the existing `match /databases/{database}/documents { ... }` wrapper, alongside the other `users/{userId}/...` subcollection rules:

```firestore
match /users/{userId}/chatMessages/{msgId} {
  allow read, write: if request.auth != null
    && request.auth.uid == userId;
}
```

## Cloud Functions (AI Coach)

The AI Coach uses a Firebase Cloud Function (`chatWithGemini`) to call
the Gemini 1.5 Flash model. Deploy once after the first build:

```bash
cd functions
npm install
firebase functions:secrets:set GEMINI_API_KEY
# paste your Gemini API key when prompted
cd ..
firebase deploy --only functions
```

The Flutter app calls this function on every chat message. If the call
fails (offline, quota, auth), the app silently falls back to a local
rule engine so the chat still works.
