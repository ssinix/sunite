# SUnite

*Find your group at Sabancı.*

SUnite is a Flutter mobile app, exclusive to Sabancı University students, for finding and forming groups of any kind. Students post and browse listings on category boards (**Course Groups**, **Erasmus**, **Startups & Projects** and **Events**), either as an existing group looking for new members or as a student looking for a group to join. Accounts are limited to `@sabanciuniv.edu` e-mail addresses, and data is stored in Firebase (Authentication + Cloud Firestore).

This repository is developed for **CS310 Mobile Application Development**, Sabancı University, 2026-2027 Fall.

## Group 32

| Member | Student ID |
| --- | --- |
| Azra At | 34090 |
| Ece Ulutaş | 35589 |
| Elif Çamlıkaya | 35191 |
| Mert Ali İlter | 34447 |

## Running the app

Built and tested with **Flutter 3.47.8** (stable channel, Dart 3.13.7) on an Android emulator (Pixel 8, API 35).

1. Start an Android emulator (Android Studio → Device Manager → ▶).
2. From the project root, run:

```bash
flutter pub get
flutter run
```

If the build stops with a message about the Android Gradle Plugin version (this happens with Flutter 3.50 and newer), run `flutter run --android-skip-build-dependency-validation`.

Checks: `flutter analyze` (lints) and `flutter test` (widget tests).

## Firebase setup

**Nothing to set up to run the app.** It is already connected to our Firebase project, and the configuration files are in the repository (`lib/firebase_options.dart` and `android/app/google-services.json`). The device needs an internet connection.

To log in, sign up with an `@sabanciuniv.edu` e-mail address or use the test account in our Step 3 PDF.

The app uses:

- **Firebase Authentication** for sign up and log in with e-mail and password
- **Cloud Firestore** for the data, in the collections `users`, `posts`, `groups` and `joinRequests`
- **Shared Preferences** for the light/dark theme, the Board filter and the last e-mail used to log in, saved on the device

To use your own Firebase project instead:

1. Create a project in the [Firebase console](https://console.firebase.google.com), turn on **Email/Password** under Authentication and create a Firestore database.
2. Run `flutterfire configure` in the project root. It replaces the configuration files.
3. Copy `firestore.rules` into Firestore → Rules and publish it.

## Repository structure

- `lib/main.dart`: app entry point, providers, theme and routes
- `lib/screens/`: one folder per screen; `main_shell.dart` holds the bottom navigation bar
- `lib/models/`: data classes, converted from and to Firestore documents with `fromMap` and `toMap`
- `lib/services/`: the only code that talks to Firebase and Shared Preferences
- `lib/providers/`: app state shared between screens (Provider)
- `lib/widgets/`: widgets used on more than one screen
- `lib/utils/`: shared colors, text styles, spacing and theme
- `assets/`: Inter font and images
- `test/`: unit and widget tests
- `firestore.rules`: who can read and change which data in Firestore
- `docs/`: project documents (Step 1 proposal, Step 2.1 wireframes)

## Credits

Font: [Inter](https://github.com/rsms/inter), SIL Open Font License 1.1.
