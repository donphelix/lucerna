import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';

void main() {
  test('survives a round trip through JSON', () {
    const settings = ReaderSettings(theme: ReaderTheme.sepia, fontScale: 1.25);

    final restoredSettings = ReaderSettings.fromJson(settings.toJson());

    expect(restoredSettings.theme, ReaderTheme.sepia);
    expect(restoredSettings.fontScale, 1.25);
  });

  test('falls back to defaults for unknown or missing values', () {
    final restoredSettings = ReaderSettings.fromJson({'theme': 'neon'});

    expect(restoredSettings.theme, ReaderSettings.defaultTheme);
    expect(restoredSettings.fontScale, ReaderSettings.defaultFontScale);
  });

  test('copies with only the given values changed', () {
    const settings = ReaderSettings(theme: ReaderTheme.dark, fontScale: 1.5);

    final copiedSettings = settings.copyWith(fontScale: 0.9);

    expect(copiedSettings.theme, ReaderTheme.dark);
    expect(copiedSettings.fontScale, 0.9);
  });
}
