import 'package:lucerna/core/settings/reader_theme.dart';

class ReaderSettings {
  const ReaderSettings({
    this.theme = defaultTheme,
    this.fontScale = defaultFontScale,
  });

  factory ReaderSettings.fromJson(Map<String, Object?> json) {
    final themeName = json[_themeKey];
    final fontScale = json[_fontScaleKey];
    return ReaderSettings(
      theme: ReaderTheme.values.asNameMap()[themeName] ?? defaultTheme,
      fontScale: fontScale is num ? fontScale.toDouble() : defaultFontScale,
    );
  }

  static const defaultTheme = ReaderTheme.light;
  static const defaultFontScale = 1.0;
  static const _themeKey = 'theme';
  static const _fontScaleKey = 'fontScale';

  final ReaderTheme theme;
  final double fontScale;

  ReaderSettings copyWith({ReaderTheme? theme, double? fontScale}) =>
      ReaderSettings(
        theme: theme ?? this.theme,
        fontScale: fontScale ?? this.fontScale,
      );

  Map<String, Object> toJson() => {
    _themeKey: theme.name,
    _fontScaleKey: fontScale,
  };
}
