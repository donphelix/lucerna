import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_line_spacing.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';

void main() {
  test('survives a round trip through JSON', () {
    const settings = ReaderSettings(
      themeChoice: ReaderThemeChoice.evening,
      fontScale: 1.25,
      font: ReaderFont.original,
      layout: ReaderLayout.scrolled,
      lineSpacing: ReaderLineSpacing.spacious,
      zoom: 1.75,
    );

    final restoredSettings = ReaderSettings.fromJson(settings.toJson());

    expect(restoredSettings.themeChoice, ReaderThemeChoice.evening);
    expect(restoredSettings.fontScale, 1.25);
    expect(restoredSettings.font, ReaderFont.original);
    expect(restoredSettings.layout, ReaderLayout.scrolled);
    expect(restoredSettings.lineSpacing, ReaderLineSpacing.spacious);
    expect(restoredSettings.zoom, 1.75);
  });

  test('falls back to defaults for unknown or missing values', () {
    final restoredSettings = ReaderSettings.fromJson({'themeChoice': 'neon'});

    expect(restoredSettings.themeChoice, ReaderSettings.defaultThemeChoice);
    expect(restoredSettings.fontScale, ReaderSettings.defaultFontScale);
    expect(restoredSettings.font, ReaderSettings.defaultFont);
    expect(restoredSettings.layout, ReaderSettings.defaultLayout);
    expect(restoredSettings.lineSpacing, ReaderSettings.defaultLineSpacing);
    expect(restoredSettings.zoom, ReaderSettings.defaultZoom);
  });

  test('copies with only the given values changed', () {
    const settings = ReaderSettings(
      themeChoice: ReaderThemeChoice.night,
      fontScale: 1.5,
    );

    final copiedSettings = settings.copyWith(fontScale: 0.9);

    expect(copiedSettings.themeChoice, ReaderThemeChoice.night);
    expect(copiedSettings.fontScale, 0.9);
  });
}
