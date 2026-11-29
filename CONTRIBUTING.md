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
   - Handle errors where they can be handled; never swallow them silently without a clear reason expressed in the code.
   - Keep files focused; one main public type per file.
4. **SOLID and design patterns.**
   - Single Responsibility: each class has one reason to change.
   - Open/Closed: add formats, sources and features as new classes registered in `providers.dart`, not by editing controllers.
   - Liskov Substitution: every implementation honours its interface; never throw `UnimplementedError` from an interface method.
   - Interface Segregation: small interfaces, with optional capabilities as separate interfaces (`HasTableOfContents`, `Restylable`).
   - Dependency Inversion: controllers depend on `lib/interfaces/`, never on concrete classes.
   - Use a design pattern when it removes real repetition or coupling (Abstract Factory, Template Method, Facade, Observer and Strategy are already in use). Do not add patterns, base classes or generic abstractions speculatively.

## Architecture

MVC with adapters, interfaces and repositories, wired with Riverpod.

| Folder | Responsibility |
|---|---|
| `lib/models/` | Plain, immutable data classes |
| `lib/interfaces/` | Abstract interfaces that controllers depend on |
| `lib/adapters/` | Turn outside formats (EPUB, later PDF) into the app's interfaces |
| `lib/repositories/` | Single source of truth for each kind of data |
| `lib/services/` | Device resources and cross-cutting helpers |
| `lib/controllers/` | Screen state and user actions (Riverpod notifiers) |
| `lib/views/` | Screens and widgets |
| `lib/providers.dart`, `lib/main.dart` | The only places that choose concrete implementations |

1. Views contain no logic. They watch state and call controller methods.
2. Controllers never import widgets and never construct adapters, repositories or services; they get them from providers, typed by interfaces.
3. The database is the source of truth.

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
