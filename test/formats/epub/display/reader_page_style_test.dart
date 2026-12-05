import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_line_spacing.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/epub/display/reader_page_style.dart';

void main() {
  test('turns reader settings into CSS colours, font and layout', () {
    const style = ReaderPageStyle(
      ReaderSettings(
        fontScale: 1.2,
        font: ReaderFont.sans,
        layout: ReaderLayout.scrolled,
      ),
      ReaderTheme.evening,
    );

    expect(style.toJson(), {
      'background': '#f1e4c8',
      'text': '#4a3a28',
      'fontScale': 1.2,
      'fontFamily': 'sans-serif',
      'layout': 'scrolled',
      'lineHeight': ReaderLineSpacing.comfortable.cssLineHeight,
    });
  });

  test('leaves the font family empty to keep the book fonts', () {
    const style = ReaderPageStyle(
      ReaderSettings(font: ReaderFont.original),
      ReaderTheme.day,
    );

    expect(style.toJson()['fontFamily'], isEmpty);
  });

  test('pads short colour values to six digits', () {
    const style = ReaderPageStyle(ReaderSettings(), ReaderTheme.midnight);

    expect(style.toJson()['background'], '#000000');
  });
}
