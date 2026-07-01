# Claros Team — Setup (Feature 1: Auth)

Follow these once. After this, `flutter run` should launch the app and Google Sign-In should work.

## 0. Prerequisites

Install once:

1. **Flutter SDK** (latest stable): https://docs.flutter.dev/get-started/install
   Verify: `flutter --version` and `flutter doctor` (resolve any red ❌).
2. **Firebase CLI**: `npm install -g firebase-tools` then `firebase login`.
3. **FlutterFire CLI**: `dart pub global activate flutterfire_cli`.

## 1. Create the Flutter project shell

The `lib/` code is already written. You need the platform folders (android/ios) that Flutter generates. From the parent folder, generate a project and copy the platform folders in, OR run this inside this folder:

```bash
flutter create . --org com.claros --project-name claros_team --platforms=android,ios
```

This adds `android/`, `ios/`, etc. without overwriting your existing `lib/` and `pubspec.yaml`.

Then fetch packages:

```bash
flutter pub get
```

## 2. Create the Firebase project

1. Go to https://console.firebase.google.com → **Add project** → name it `claros-team` (Analytics optional).
2. In the console: **Build → Authentication → Get started → Sign-in method → Google → Enable**. Set a support email and save.
3. **Build → Firestore Database → Create database** → start in **production mode** → pick your region.

## 3. Connect Firebase to the app (generates firebase_options.dart)

From this project folder:

```bash
flutterfire configure --project=claros-team
```

- Select platforms: Android (and iOS if needed).
- When prompted for the Android application id, use: **com.claros.teamapp**
- This generates `lib/firebase_options.dart` (imported by `main.dart`) and drops `google-services.json` / `GoogleService-Info.plist` in place.

## 4. Android: SHA fingerprints (REQUIRED for Google Sign-In)

Google Sign-In on Android fails silently without a registered SHA-1.

```bash
cd android
./gradlew signingReport      # Windows: gradlew signingReport
```

Copy the **SHA1** (and SHA256) from the `debug` variant → Firebase Console → Project settings → your Android app → **Add fingerprint**. Then re-run:

```bash
flutterfire configure --project=claros-team
```

so the updated `google-services.json` is pulled down.

> Minimum Android SDK: ensure `android/app/build.gradle` has `minSdkVersion 23` (Firebase Auth requirement). Bump it if `flutter create` set it lower.

## 5. iOS only (skip if Android-only)

In `ios/Runner/Info.plist` add the reversed client ID from `GoogleService-Info.plist` as a URL scheme. See https://firebase.flutter.dev/docs/auth/social#google for the exact block.

## 6. Run

```bash
flutter run
```

You should see the login screen → tap **Sign in with Google** → land on the welcome placeholder showing your name, email, and role. A `users/{uid}` document is created in Firestore.

## 7. Make yourself admin (one-time, manual)

New users default to `role: member`. To grant admin (needed later for posting notices / creating polls):

Firestore Console → `users` → your document → edit `role` field → set to `admin`.

---

See `FIRESTORE_SCHEMA.md` for the data model and security rules.
