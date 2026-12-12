import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_line_spacing.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';

class ReaderSettings {
  const ReaderSettings({
    this.themeChoice = defaultThemeChoice,
    this.fontScale = defaultFontScale,
    this.font = defaultFont,
    this.layout = defaultLayout,
    this.lineSpacing = defaultLineSpacing,
    this.zoom = defaultZoom,
  });

  factory ReaderSettings.fromJson(Map<String, Object?> json) {
    final fontScale = json[_fontScaleKey];
    final zoom = json[_zoomKey];
    return ReaderSettings(
      themeChoice:
          ReaderThemeChoice.values.asNameMap()[json[_themeChoiceKey]] ??
          defaultThemeChoice,
      fontScale: fontScale is num ? fontScale.toDouble() : defaultFontScale,
      font: ReaderFont.values.asNameMap()[json[_fontKey]] ?? defaultFont,
      layout:
          ReaderLayout.values.asNameMap()[json[_layoutKey]] ?? defaultLayout,
      lineSpacing:
          ReaderLineSpacing.values.asNameMap()[json[_lineSpacingKey]] ??
          defaultLineSpacing,
      zoom: zoom is num ? zoom.toDouble() : defaultZoom,
    );
  }

  static const defaultThemeChoice = ReaderThemeChoice.automatic;
  static const defaultFontScale = 1.0;
  static const defaultFont = ReaderFont.serif;
  static const defaultLayout = ReaderLayout.paged;
  static const defaultLineSpacing = ReaderLineSpacing.comfortable;
  static const defaultZoom = 1.0;
  static const _themeChoiceKey = 'themeChoice';
  static const _fontScaleKey = 'fontScale';
  static const _fontKey = 'font';
  static const _layoutKey = 'layout';
  static const _lineSpacingKey = 'lineSpacing';
  static const _zoomKey = 'zoom';

  final ReaderThemeChoice themeChoice;
  final double fontScale;
  final ReaderFont font;
  final ReaderLayout layout;
  final ReaderLineSpacing lineSpacing;
  final double zoom;

  ReaderSettings copyWith({
    ReaderThemeChoice? themeChoice,
    double? fontScale,
    ReaderFont? font,
    ReaderLayout? layout,
    ReaderLineSpacing? lineSpacing,
    double? zoom,
  }) => ReaderSettings(
    themeChoice: themeChoice ?? this.themeChoice,
    fontScale: fontScale ?? this.fontScale,
    font: font ?? this.font,
    layout: layout ?? this.layout,
    lineSpacing: lineSpacing ?? this.lineSpacing,
    zoom: zoom ?? this.zoom,
  );

  @override
  bool operator ==(Object other) =>
      other is ReaderSettings &&
      other.themeChoice == themeChoice &&
      other.fontScale == fontScale &&
      other.font == font &&
      other.layout == layout &&
      other.lineSpacing == lineSpacing &&
      other.zoom == zoom;

  @override
  int get hashCode =>
      Object.hash(themeChoice, fontScale, font, layout, lineSpacing, zoom);

  Map<String, Object> toJson() => {
    _themeChoiceKey: themeChoice.name,
    _fontScaleKey: fontScale,
    _fontKey: font.name,
    _layoutKey: layout.name,
    _lineSpacingKey: lineSpacing.name,
    _zoomKey: zoom,
  };
}
