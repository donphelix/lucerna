import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/reader_font.dart';
import 'package:lucerna/core/settings/reader_layout.dart';
import 'package:lucerna/core/settings/reader_line_spacing.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';
import 'package:lucerna/formats/epub/reader_page_style.dart';

void main() {
  test('turns reader settings into CSS colours, font and layout', () {
    const style = ReaderPageStyle(
      ReaderSettings(
        theme: ReaderTheme.sepia,
        fontScale: 1.2,
        font: ReaderFont.sans,
        layout: ReaderLayout.scrolled,
      ),
    );

    expect(style.toJson(), {
      'background': '#f4ecd8',
      'text': '#3b2f2f',
      'fontScale': 1.2,
      'fontFamily': 'sans-serif',
      'layout': 'scrolled',
      'lineHeight': ReaderLineSpacing.comfortable.cssLineHeight,
    });
  });

  test('leaves the font family empty to keep the book fonts', () {
    const style = ReaderPageStyle(ReaderSettings(font: ReaderFont.original));

    expect(style.toJson()['fontFamily'], isEmpty);
  });

  test('pads short colour values to six digits', () {
    const style = ReaderPageStyle(ReaderSettings(theme: ReaderTheme.dark));

    expect(style.toJson()['background'], '#121212');
  });
}
