# Contributing to Lucerna

Thanks for your interest in improving Lucerna. Every change follows the rules below, whatever editor or tools you use.

## Before you start

For anything bigger than a small fix, open an issue first so we can agree on the approach.

## Development setup

Requirements: Flutter 3.50 or later (Dart 3.14+) and the Android SDK.

```bash
flutter pub get
flutter analyze
flutter test
dart format .
flutter run
```

## Code rules

1. **No comments.** Do not write `//`, `/* */` or `///` comments. If code needs explaining, make it explain itself: rename it, extract a well-named function, or introduce a named constant.
2. **Descriptive names.** Names say what a thing is or does, in full words: `bookDirectory`, not `dir`; `readingSession`, not `s`; `onPageTurned`, not `cb`. No single-letter names, including in lambdas and loops. Booleans read as questions: `isOpen`, `hasCover`, `canRestyle`.
3. **Clean code.**
   - Small functions that do one thing, at one level of abstraction.
   - No magic numbers or strings; use named constants.
   - No dead code, unused parameters or commented-out code.
   - Prefer immutability: `final`, `const` and immutable models.
   - Write the type of a variable that changes instead of `var`: `double fractionRead = 0.0;`, `for (int index = 0; …)`.
   - Put braces around the body of every `if`, `else`, `for` and `while`, even a single `return` or `continue`. `flutter analyze` enforces this (`always_put_control_body_on_new_line` with `curly_braces_in_flow_control_structures`).
   - Give a value its own small class when it has behaviour, instead of working on bare records or numbers: a `ReadStretch` knows its `length` and whether it `overlaps` another.
   - Handle errors where they can be handled; never swallow them silently without a clear reason expressed in the code.
   - Keep files focused; one main public type per file.
4. **SOLID and design patterns.**
   - Single Responsibility: each class has one reason to change.
   - Open/Closed: add formats, sources and features as new classes registered in a `*_providers.dart` file (a new format in `formats/format_providers.dart`), not by editing controllers.
   - Liskov Substitution: every implementation honours its interface; never throw `UnimplementedError` from an interface method.
   - Interface Segregation: small interfaces, with optional capabilities as separate interfaces (`HasTableOfContents`, `Restylable`).
   - Dependency Inversion: controllers depend on interfaces in `domain/`, `formats/` or `core/`, never on concrete classes.
   - Use a design pattern when it removes real repetition or coupling (Abstract Factory, Template Method, Facade, Observer and Strategy are already in use). Do not add patterns, base classes or generic abstractions speculatively.

## Architecture

Feature-first, with layers inside each feature, wired with Riverpod.

```
lib/
  main.dart     Startup: opens the database, storage and book server
  app/          The app shell: theme and home tabs
  core/         Shared by everything: books, storage, database, settings, book server, common widgets
  formats/      Pluggable book formats: contracts, registry and base adapter
    epub/       Everything EPUB
    docx/       Word documents, converted to EPUB-style chapters at import
    pdf/        PDF, read with pdfrx
  features/
    library/    Importing and managing books
    reader/     Reading, position and display settings
    routine/    Reading time, goal and streak
    reminder/   The daily reminder to reach the goal
    settings/   App-wide preferences, such as the default reading look
```

Each feature has the same layers:

| Layer | Holds |
|---|---|
| `domain/` | Plain, immutable models and the interfaces the feature depends on |
| `data/` | Implementations: repositories, device services and observers |
| `presentation/` | Controllers (Riverpod notifiers), screens and widgets |
| `<feature>_providers.dart` | Chooses the concrete implementation for each interface |

Inside each layer, files are grouped by role:

| Layer | Folder | Holds |
|---|---|---|
| `domain/` | `models/` | Plain, immutable data, such as `Reminder` or `ReadingSession` |
| | `interfaces/` | What the feature needs from outside: repositories, pickers, schedulers |
| | `logic/` | Pure rules with no state, such as `ReminderPlanner` or `TimeLeftEstimator` |
| | `exceptions/` | The feature's errors |
| `data/` | `repositories/` | Database implementations of the repository interfaces |
| | `device/` | Platform features: file pickers, notifications, platform channels, audio |
| | `services/` | Long-lived workers and observers, such as `BookImporter` or `SessionTracker` |
| `presentation/` | `screens/` | Full screens |
| | `controllers/` | Controllers, their state and the stream providers they drive |
| | `widgets/` | Cards, sheets, sections and labels |

`core/` and `formats/` use the same folder names where they fit (`formats/interfaces/`, `core/settings/models/`, `core/books/device/`); small, closely related groups such as `core/book_server/` stay flat. An interface and its implementation never share a folder: `core/settings/interfaces/settings_repository.dart` and `core/settings/repositories/local_settings_repository.dart`. A folder exists only once it holds a file, and every feature uses the same names, even when a layer has only one or two files.

1. Dependencies point inward: `app` → `features` → `formats` → `core`. `core` imports nothing from the others, and `formats` imports nothing from `features` or `app`.
2. A feature may use another feature only through its domain, its providers or its screens. Today `library` depends on `reader` to open books and to refresh after reading, `routine` depends on `reader` to hear reader events and to refresh the time left when the goal changes, `reminder` depends on `library` and `routine` to know the current book and today's reading, `settings` shows the `reminder` settings and the `backup` section, and `reader` depends on no other feature. The app shell opens the book of a tapped reminder. When a feature must react to another that depends on it, it declares an interface in its own domain and `main.dart` plugs in the implementation: the reader shows `GoalCelebrations`, which the routine provides.
3. Views contain no logic. They watch state and call controller methods.
4. Controllers never import widgets and never construct repositories or services; they get them from providers, typed by interfaces.
5. Only the `*_providers.dart` files and `main.dart` choose concrete implementations.
6. The database is the source of truth.
7. Tests mirror the `lib/` layout, folder for folder: the test for `lib/features/reminder/domain/logic/reminder_planner.dart` is `test/features/reminder/domain/logic/reminder_planner_test.dart`. Shared fakes live in `test/support/`.

## Testing

- Unit-test parsers, repositories, controllers and statistics with fake implementations of the interfaces.
- EPUB fixtures live in `test/fixtures/books/`. Only add books that are in the public domain or openly licensed (for example from Project Gutenberg or Standard Ebooks), and note the source in the pull request.

## Pull requests

1. Create a branch from `main`.
2. Keep each pull request focused on one change.
3. Make sure `flutter analyze` reports no issues and `flutter test` passes.
4. Format your code with `dart format .`.
5. Add or update tests for behaviour you change.
6. Add a line to the `[Unreleased]` section of [CHANGELOG.md](CHANGELOG.md) for any change users will notice, under `Added`, `Changed`, `Fixed` or `Removed`.

## License

By contributing, you agree that your contributions are licensed under the [Apache License 2.0](LICENSE).
