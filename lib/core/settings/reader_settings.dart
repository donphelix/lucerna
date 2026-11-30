import 'package:lucerna/core/settings/reader_font.dart';
import 'package:lucerna/core/settings/reader_layout.dart';
import 'package:lucerna/core/settings/reader_theme.dart';

class ReaderSettings {
  const ReaderSettings({
    this.theme = defaultTheme,
    this.fontScale = defaultFontScale,
    this.font = defaultFont,
    this.layout = defaultLayout,
  });

  factory ReaderSettings.fromJson(Map<String, Object?> json) {
    final fontScale = json[_fontScaleKey];
    return ReaderSettings(
      theme: ReaderTheme.values.asNameMap()[json[_themeKey]] ?? defaultTheme,
      fontScale: fontScale is num ? fontScale.toDouble() : defaultFontScale,
      font: ReaderFont.values.asNameMap()[json[_fontKey]] ?? defaultFont,
      layout:
          ReaderLayout.values.asNameMap()[json[_layoutKey]] ?? defaultLayout,
    );
  }

  static const defaultTheme = ReaderTheme.light;
  static const defaultFontScale = 1.0;
  static const defaultFont = ReaderFont.serif;
  static const defaultLayout = ReaderLayout.paged;
  static const _themeKey = 'theme';
  static const _fontScaleKey = 'fontScale';
  static const _fontKey = 'font';
  static const _layoutKey = 'layout';

  final ReaderTheme theme;
  final double fontScale;
  final ReaderFont font;
  final ReaderLayout layout;

  ReaderSettings copyWith({
    ReaderTheme? theme,
    double? fontScale,
    ReaderFont? font,
    ReaderLayout? layout,
  }) => ReaderSettings(
    theme: theme ?? this.theme,
    fontScale: fontScale ?? this.fontScale,
    font: font ?? this.font,
    layout: layout ?? this.layout,
  );

  Map<String, Object> toJson() => {
    _themeKey: theme.name,
    _fontScaleKey: fontScale,
    _fontKey: font.name,
    _layoutKey: layout.name,
  };
}
