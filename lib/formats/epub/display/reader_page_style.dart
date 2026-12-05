import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';

class ReaderPageStyle {
  const ReaderPageStyle(this.settings, this.theme);

  static const _rgbMask = 0xFFFFFF;
  static const _hexadecimal = 16;
  static const _cssHexColorDigits = 6;
  static const _keepBookFonts = '';

  final ReaderSettings settings;
  final ReaderTheme theme;

  Map<String, Object> toJson() => {
    'background': _cssColor(theme.backgroundColorValue),
    'text': _cssColor(theme.textColorValue),
    'fontScale': settings.fontScale,
    'fontFamily': settings.font.cssFontFamily ?? _keepBookFonts,
    'layout': settings.layout.name,
    'lineHeight': settings.lineSpacing.cssLineHeight,
  };

  static String _cssColor(int argbColorValue) =>
      '#${(argbColorValue & _rgbMask).toRadixString(_hexadecimal).padLeft(_cssHexColorDigits, '0')}';
}
