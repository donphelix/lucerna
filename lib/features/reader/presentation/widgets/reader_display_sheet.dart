import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/reader_font.dart';
import 'package:lucerna/core/settings/reader_layout.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';

class ReaderDisplaySheet extends StatefulWidget {
  const ReaderDisplaySheet({
    super.key,
    required this.initialSettings,
    required this.onSettingsChanged,
  });

  static const themeHeading = 'Theme';
  static const textSizeHeading = 'Text size';
  static const fontHeading = 'Font';
  static const layoutHeading = 'Page turning';
  static const smallestFontScale = 0.8;
  static const largestFontScale = 1.8;
  static const _fontScaleSteps = 10;
  static const _percent = 100;
  static const _padding = EdgeInsets.fromLTRB(24, 0, 24, 32);
  static const _headingSpacing = 8.0;
  static const _sectionSpacing = 16.0;

  static Future<void> show(
    BuildContext context, {
    required ReaderSettings initialSettings,
    required ValueChanged<ReaderSettings> onSettingsChanged,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => ReaderDisplaySheet(
      initialSettings: initialSettings,
      onSettingsChanged: onSettingsChanged,
    ),
  );

  final ReaderSettings initialSettings;
  final ValueChanged<ReaderSettings> onSettingsChanged;

  @override
  State<ReaderDisplaySheet> createState() => _ReaderDisplaySheetState();
}

class _ReaderDisplaySheetState extends State<ReaderDisplaySheet> {
  late ReaderSettings _settings = widget.initialSettings;

  void _selectTheme(Set<ReaderTheme> selectedThemes) {
    setState(
      () => _settings = _settings.copyWith(theme: selectedThemes.single),
    );
    widget.onSettingsChanged(_settings);
  }

  void _selectFont(Set<ReaderFont> selectedFonts) {
    setState(() => _settings = _settings.copyWith(font: selectedFonts.single));
    widget.onSettingsChanged(_settings);
  }

  void _selectLayout(Set<ReaderLayout> selectedLayouts) {
    setState(
      () => _settings = _settings.copyWith(layout: selectedLayouts.single),
    );
    widget.onSettingsChanged(_settings);
  }

  void _previewFontScale(double fontScale) =>
      setState(() => _settings = _settings.copyWith(fontScale: fontScale));

  void _applyFontScale(double fontScale) => widget.onSettingsChanged(_settings);

  @override
  Widget build(BuildContext context) {
    final headingStyle = Theme.of(context).textTheme.titleSmall;
    return SafeArea(
      child: Padding(
        padding: ReaderDisplaySheet._padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(ReaderDisplaySheet.themeHeading, style: headingStyle),
            const SizedBox(height: ReaderDisplaySheet._headingSpacing),
            SegmentedButton<ReaderTheme>(
              segments: [
                for (final readerTheme in ReaderTheme.values)
                  ButtonSegment(
                    value: readerTheme,
                    label: Text(readerTheme.label),
                  ),
              ],
              selected: {_settings.theme},
              onSelectionChanged: _selectTheme,
            ),
            const SizedBox(height: ReaderDisplaySheet._sectionSpacing),
            Text(ReaderDisplaySheet.fontHeading, style: headingStyle),
            const SizedBox(height: ReaderDisplaySheet._headingSpacing),
            SegmentedButton<ReaderFont>(
              segments: [
                for (final readerFont in ReaderFont.values)
                  ButtonSegment(
                    value: readerFont,
                    label: Text(readerFont.label),
                  ),
              ],
              selected: {_settings.font},
              onSelectionChanged: _selectFont,
            ),
            const SizedBox(height: ReaderDisplaySheet._sectionSpacing),
            Text(ReaderDisplaySheet.layoutHeading, style: headingStyle),
            const SizedBox(height: ReaderDisplaySheet._headingSpacing),
            SegmentedButton<ReaderLayout>(
              segments: [
                for (final readerLayout in ReaderLayout.values)
                  ButtonSegment(
                    value: readerLayout,
                    label: Text(readerLayout.label),
                  ),
              ],
              selected: {_settings.layout},
              onSelectionChanged: _selectLayout,
            ),
            const SizedBox(height: ReaderDisplaySheet._sectionSpacing),
            Text(ReaderDisplaySheet.textSizeHeading, style: headingStyle),
            Slider(
              value: _settings.fontScale,
              min: ReaderDisplaySheet.smallestFontScale,
              max: ReaderDisplaySheet.largestFontScale,
              divisions: ReaderDisplaySheet._fontScaleSteps,
              label:
                  '${(_settings.fontScale * ReaderDisplaySheet._percent).round()}%',
              onChanged: _previewFontScale,
              onChangeEnd: _applyFontScale,
            ),
          ],
        ),
      ),
    );
  }
}
