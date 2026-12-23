# Lucerna

A lightweight, open-source reader for EPUB, PDF and Word documents, with a simple reading routine, built with Flutter.

> **Status:** early development. Android comes first; iOS and macOS will follow from the same codebase.

## Features (version 1)

- Import EPUB, PDF and Word (.docx) files from your device, or open them with Lucerna from Files, Google Drive or the share menu
  - Word documents are turned into chapters at their Heading 1 headings and read like EPUB books
  - PDFs keep their layout: pages or scrolling, zoom, bookmarks as contents, and theme tints
- Library with covers, titles, authors and reading progress
- Reader with page turning or scrolling, Day, Evening, Night and Midnight themes that can follow the time of day, a choice of fonts, adjustable text size, page numbers and a table of contents
- Reading position saved automatically
- Reading routine: daily goal, today's minutes, streak, the last 7 days and reminders through the day

Not supported: the old binary Word format (.doc); save it as .docx or PDF first. Planned later: the Project Gutenberg catalog, bookmarks and sync.

The PDF engine (PDFium) adds about 7 MB to the app on a phone.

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
