# Contributing to Lucerna

Thanks for your interest in improving Lucerna.

## Before you start

- For anything bigger than a small fix, open an issue first so we can agree on the approach.
- Read [CLAUDE.md](CLAUDE.md). It holds the code rules and architecture every change must follow, whether you write code by hand or with an AI assistant. In short: no comments, descriptive names, clean code, and SOLID. Views hold no logic, controllers work through `interfaces/`, and only `providers.dart` and `main.dart` choose concrete classes.

## Development setup

```bash
flutter pub get
flutter analyze
flutter test
```

## Pull requests

1. Create a branch from `main`.
2. Keep each pull request focused on one change.
3. Make sure `flutter analyze` reports no issues and `flutter test` passes.
4. Format your code with `dart format .`.
5. Add or update tests for behaviour you change, especially in the EPUB parser and the routine statistics.

## Test books

Parser tests use real EPUB files in `test/fixtures/books/`. Only add books that are in the public domain or openly licensed (for example from Project Gutenberg or Standard Ebooks), and note the source in the pull request.

## License

By contributing, you agree that your contributions are licensed under the [Apache License 2.0](LICENSE).
