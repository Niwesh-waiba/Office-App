# Claros Team

Claros internal team productivity app, built with Flutter + Firebase.

## Features

- **Auth** — Google Sign-In; profiles stored in `users` (member/admin roles).
- **Home** — set your daily status (In Office / Remote / Out), read notices,
  and vote in the day's lunch poll. Admins can post notices and create polls.
- **Team** — see everyone's status for today at a glance, with a summary count.
- **Activity** — log distance and compete on a weekly team leaderboard.
- **Profile** — your account details, role badge, and sign out.

## Architecture

Feature-first layout under `lib/features/<feature>/` with
`models / services / providers / screens`. State is managed with `provider`
(`ChangeNotifier`); Firestore access is isolated in service classes. Shared
pieces live in `lib/core/` (theme, collection-name constants). The signed-in
app is a bottom-navigation shell (`lib/features/shell/main_shell.dart`).

## Getting started

See [SETUP.md](SETUP.md) for first-time Firebase setup, then:

```bash
flutter pub get
flutter run
```

Data model and security rules are documented in
[FIRESTORE_SCHEMA.md](FIRESTORE_SCHEMA.md).

## Tests

```bash
flutter test
```
