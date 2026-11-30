# Lucerna

A lightweight, open-source EPUB reader with a simple reading routine, built with Flutter.

> **Status:** early development. Android comes first; iOS and macOS will follow from the same codebase.

## Features (version 1)

- Import EPUB files from your device
- Library with covers, titles, authors and reading progress
- Reader with page turning or scrolling, light, sepia and dark themes, a choice of fonts, adjustable text size, page numbers and a table of contents
- Reading position saved automatically
- Reading routine: daily goal, today's minutes, streak and the last 7 days

Planned later: PDF, the Project Gutenberg catalog, reminders, bookmarks and sync.

## Getting started

Requirements:

- Flutter 3.50 or later (Dart 3.14+)
- Android SDK with command-line tools, and a device or emulator

```bash
flutter pub get
flutter run
```

Run `flutter doctor` if anything is missing.

## Release builds

Without a signing key, release builds are signed with the debug key, which is fine for testing but not for publishing. To sign with your own key, create `android/key.properties` (it is ignored by git):

```properties
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Then build:

```bash
flutter build appbundle
```

See [Signing the app](https://docs.flutter.dev/deployment/android#sign-the-app) for how to create a keystore.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## Contributing

Contributions are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## License

Licensed under the [Apache License 2.0](LICENSE).
