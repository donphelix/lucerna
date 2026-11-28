# CLAUDE.md

Lucerna is an open-source EPUB reader with a reading routine, built with Flutter. Android comes first; iOS and macOS follow later from the same codebase.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
dart format .
flutter run
```

Flutter SDK: `~/development/flutter` (Flutter 3.50, Dart 3.14).

## Local documents

`docs/` is local-only and ignored by git. It holds the working plans:

- `docs/IMPLEMENTATION_PLAN.md`: architecture, decisions and reference code
- `docs/PHASES.md`: build order and the definition of done for each phase

The reference code in the plan contains comments and short names. When implementing from it, rewrite it to follow the code rules below; do not copy it verbatim.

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
   - Use a design pattern when it removes real repetition or coupling (Abstract Factory, Template Method, Facade, Observer, Strategy are already in use). Do not add patterns, base classes or generic abstractions speculatively.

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

Rules:

1. Views contain no logic. They watch state and call controller methods.
2. Controllers never import widgets and never construct adapters, repositories or services; they get them from providers, typed by interfaces.
3. The database is the source of truth.

## Testing

- Unit-test parsers, repositories, controllers and statistics with fake implementations of the interfaces.
- EPUB fixtures live in `test/fixtures/books/` and must be public domain or openly licensed.
