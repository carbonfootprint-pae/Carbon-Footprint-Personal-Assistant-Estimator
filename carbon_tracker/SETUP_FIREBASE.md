# Firebase Setup

The app uses Firebase Authentication for identity and Cloud Firestore for user
profiles, activity logs, energy, flights, carbon scores, and AI Coach history.
The current repository does not require Cloud Functions.

## Prerequisites

- Flutter 3.44 or newer
- A Firebase project and Google account
- Firebase CLI: `npm install -g firebase-tools`
- FlutterFire CLI: `dart pub global activate flutterfire_cli`

Log in to Firebase before continuing:

```bash
firebase login
```

## 1. Create and configure Firebase

1. Create a project at <https://console.firebase.google.com/>.
2. Open Authentication, select Sign-in method, and enable Email/Password.
3. Enable Google Sign-In and choose a support email.
4. Open Firestore Database and create a database in production mode.
5. Register the platforms that you intend to run.

For Android Google Sign-In, add the debug and release SHA-1 and SHA-256
fingerprints to the Android Firebase app. You can display the fingerprints with:

```bash
cd android
./gradlew signingReport
cd ..
```

On Windows PowerShell, use `./gradlew.bat signingReport` instead.

## 2. Generate platform configuration

From this `carbon_tracker/` directory:

```bash
flutterfire configure
```

Choose your Firebase project and platforms. This generates
`lib/firebase_options.dart` and the required platform files such as
`android/app/google-services.json`.

The Firebase API key in generated client configuration identifies the Firebase
project; it is not an administrator secret. Firestore rules and Authentication
still enforce access. Never commit service-account JSON or private server keys.

## 3. Deploy security rules

The included `firestore.rules` grants authenticated users access only to their
own profile, nested data, and owned `dailyLogs` mirror documents.

Select the project and deploy:

```bash
firebase use --add
firebase deploy --only firestore:rules
```

## 4. Install and run

```bash
flutter pub get
flutter run
```

The AI Coach works locally without another backend. To enable optional Groq
responses without placing a key in source control:

```bash
flutter run --dart-define=GROQ_API_KEY=your_key_here
```

For production, put the AI provider key behind a server endpoint or Cloud
Function. Values embedded in a mobile build can be extracted even when they
were supplied with `--dart-define`.

## Smoke test

1. Create an email/password account and complete email verification.
2. Sign out and sign in again.
3. Add a daily log, energy value, and flight.
4. Restart the app and verify that the records reload.
5. Send an AI Coach message and confirm a local or Groq reply appears.
6. Test Google Sign-In on a physical device or emulator with Google Play.

## Troubleshooting

- `Firebase is not configured`: run `flutterfire configure` for the current
  platform and rebuild.
- `PERMISSION_DENIED`: deploy `firestore.rules` and verify that the user is
  authenticated.
- Google developer error 10: confirm package name, SHA fingerprints, and the
  Google provider configuration.
- No verification email: check spam and the Firebase Authentication user list.
- iOS CocoaPods errors: run `cd ios && pod install --repo-update` on macOS.
