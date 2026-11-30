import 'package:lucerna/core/settings/reader_settings.dart';

class ReaderPageStyle {
  const ReaderPageStyle(this.settings);

  static const _rgbMask = 0xFFFFFF;
  static const _hexadecimal = 16;
  static const _cssHexColorDigits = 6;
  static const _keepBookFonts = '';

  final ReaderSettings settings;

  Map<String, Object> toJson() => {
    'background': _cssColor(settings.theme.backgroundColorValue),
    'text': _cssColor(settings.theme.textColorValue),
    'fontScale': settings.fontScale,
    'fontFamily': settings.font.cssFontFamily ?? _keepBookFonts,
    'layout': settings.layout.name,
    'lineHeight': settings.lineSpacing.cssLineHeight,
  };

  static String _cssColor(int argbColorValue) =>
      '#${(argbColorValue & _rgbMask).toRadixString(_hexadecimal).padLeft(_cssHexColorDigits, '0')}';
}
