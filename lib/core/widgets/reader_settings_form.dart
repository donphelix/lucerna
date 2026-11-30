import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/reader_font.dart';
import 'package:lucerna/core/settings/reader_layout.dart';
import 'package:lucerna/core/settings/reader_line_spacing.dart';
import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/settings/reader_theme.dart';

class ReaderSettingsForm extends StatefulWidget {
  const ReaderSettingsForm({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  static const themeHeading = 'Theme';
  static const fontHeading = 'Font';
  static const lineSpacingHeading = 'Line spacing';
  static const layoutHeading = 'Page turning';
  static const textSizeHeading = 'Text size';
  static const restoreDefaultsLabel = 'Restore defaults';
  static const smallestFontScale = 0.8;
  static const largestFontScale = 1.8;
  static const _fontScaleSteps = 10;
  static const _percent = 100;
  static const _headingSpacing = 8.0;
  static const _sectionSpacing = 16.0;

  final ReaderSettings settings;
  final ValueChanged<ReaderSettings> onSettingsChanged;

  @override
  State<ReaderSettingsForm> createState() => _ReaderSettingsFormState();
}

class _ReaderSettingsFormState extends State<ReaderSettingsForm> {
  late double _previewedFontScale = widget.settings.fontScale;

  @override
  void didUpdateWidget(ReaderSettingsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    _previewedFontScale = widget.settings.fontScale;
  }

  void _change(ReaderSettings changedSettings) =>
      widget.onSettingsChanged(changedSettings);

  void _previewFontScale(double fontScale) =>
      setState(() => _previewedFontScale = fontScale);

  void _applyFontScale(double fontScale) =>
      _change(widget.settings.copyWith(fontScale: fontScale));

  void _restoreDefaults() => _change(const ReaderSettings());

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChoiceSection<ReaderTheme>(
          heading: ReaderSettingsForm.themeHeading,
          choices: ReaderTheme.values,
          labelOf: (readerTheme) => readerTheme.label,
          selected: settings.theme,
          onSelected: (theme) => _change(settings.copyWith(theme: theme)),
        ),
        _ChoiceSection<ReaderFont>(
          heading: ReaderSettingsForm.fontHeading,
          choices: ReaderFont.values,
          labelOf: (readerFont) => readerFont.label,
          selected: settings.font,
          onSelected: (font) => _change(settings.copyWith(font: font)),
        ),
        _ChoiceSection<ReaderLineSpacing>(
          heading: ReaderSettingsForm.lineSpacingHeading,
          choices: ReaderLineSpacing.values,
          labelOf: (lineSpacing) => lineSpacing.label,
          selected: settings.lineSpacing,
          onSelected: (lineSpacing) =>
              _change(settings.copyWith(lineSpacing: lineSpacing)),
        ),
        _ChoiceSection<ReaderLayout>(
          heading: ReaderSettingsForm.layoutHeading,
          choices: ReaderLayout.values,
          labelOf: (readerLayout) => readerLayout.label,
          selected: settings.layout,
          onSelected: (layout) => _change(settings.copyWith(layout: layout)),
        ),
        Text(
          ReaderSettingsForm.textSizeHeading,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Slider(
          value: _previewedFontScale,
          min: ReaderSettingsForm.smallestFontScale,
          max: ReaderSettingsForm.largestFontScale,
          divisions: ReaderSettingsForm._fontScaleSteps,
          label:
              '${(_previewedFontScale * ReaderSettingsForm._percent).round()}%',
          onChanged: _previewFontScale,
          onChangeEnd: _applyFontScale,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.restart_alt),
            label: const Text(ReaderSettingsForm.restoreDefaultsLabel),
            onPressed: _restoreDefaults,
          ),
        ),
      ],
    );
  }
}

class _ChoiceSection<Choice> extends StatelessWidget {
  const _ChoiceSection({
    required this.heading,
    required this.choices,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
  });

  final String heading;
  final List<Choice> choices;
  final String Function(Choice choice) labelOf;
  final Choice selected;
  final ValueChanged<Choice> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: ReaderSettingsForm._sectionSpacing),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ReaderSettingsForm._headingSpacing,
      children: [
        Text(heading, style: Theme.of(context).textTheme.titleSmall),
        SegmentedButton<Choice>(
          segments: [
            for (final choice in choices)
              ButtonSegment(value: choice, label: Text(labelOf(choice))),
          ],
          selected: {selected},
          onSelectionChanged: (selectedChoices) =>
              onSelected(selectedChoices.single),
        ),
      ],
    ),
  );
}
