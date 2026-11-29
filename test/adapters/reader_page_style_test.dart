import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/adapters/reader_page_style.dart';
import 'package:lucerna/models/reader_settings.dart';
import 'package:lucerna/models/reader_theme.dart';

void main() {
  test('turns reader settings into CSS colours and a font scale', () {
    const style = ReaderPageStyle(
      ReaderSettings(theme: ReaderTheme.sepia, fontScale: 1.2),
    );

    expect(style.toJson(), {
      'background': '#f4ecd8',
      'text': '#3b2f2f',
      'fontScale': 1.2,
    });
  });

  test('pads short colour values to six digits', () {
    const style = ReaderPageStyle(ReaderSettings(theme: ReaderTheme.dark));

    expect(style.toJson()['background'], '#121212');
  });
}
