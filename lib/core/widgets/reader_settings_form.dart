import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/clock_time_format.dart';
import 'package:lucerna/core/settings/models/reader_font.dart';
import 'package:lucerna/core/settings/models/reader_layout.dart';
import 'package:lucerna/core/settings/models/reader_line_spacing.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme_choice.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

class ReaderSettingsForm extends StatefulWidget {
  const ReaderSettingsForm({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
    this.defaultSettings = const ReaderSettings(),
    this.themeTimes = const ThemeTimes(),
    this.showsTextSettings = true,
    this.showsLayout = true,
    this.showsZoom = false,
  });

  static const themeHeading = 'Theme';
  static const fontHeading = 'Font';
  static const lineSpacingHeading = 'Line spacing';
  static const layoutHeading = 'Page turning';
  static const textSizeHeading = 'Text size';
  static const zoomHeading = 'Zoom';
  static const restoreDefaultsLabel = 'Restore defaults';
  static const smallestFontScale = 0.8;
  static const largestFontScale = 1.8;
  static const _fontScaleSteps = 10;
  static const smallestZoom = 1.0;
  static const largestZoom = 3.0;
  static const _zoomSteps = 8;
  static const _percent = 100;
  static const _headingSpacing = 8.0;
  static const _sectionSpacing = 16.0;

  final ReaderSettings settings;
  final ValueChanged<ReaderSettings> onSettingsChanged;
  final ReaderSettings defaultSettings;
  final ThemeTimes themeTimes;
  final bool showsTextSettings;
  final bool showsLayout;
  final bool showsZoom;

  static String percentLabel(double scale) => '${(scale * _percent).round()}%';

  static String automaticThemeHint(
    ThemeTimes themeTimes,
    String Function(int minutesAfterMidnight) formatTime,
  ) => [
    for (final theme in themeTimes.themesInDayOrder)
      '${theme.label} from ${formatTime(themeTimes.startOf(theme))}',
  ].join(', ');

  @override
  State<ReaderSettingsForm> createState() => _ReaderSettingsFormState();
}

class _ReaderSettingsFormState extends State<ReaderSettingsForm> {
  late double _previewedFontScale = widget.settings.fontScale;
  late double _previewedZoom = widget.settings.zoom;

  @override
  void didUpdateWidget(ReaderSettingsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    _previewedFontScale = widget.settings.fontScale;
    _previewedZoom = widget.settings.zoom;
  }

  void _change(ReaderSettings changedSettings) =>
      widget.onSettingsChanged(changedSettings);

  void _previewFontScale(double fontScale) =>
      setState(() => _previewedFontScale = fontScale);

  void _applyFontScale(double fontScale) =>
      _change(widget.settings.copyWith(fontScale: fontScale));

  void _previewZoom(double zoom) => setState(() => _previewedZoom = zoom);

  void _applyZoom(double zoom) => _change(widget.settings.copyWith(zoom: zoom));

  void _restoreDefaults() => _change(widget.defaultSettings);

  List<Widget> _fontSettings(ReaderSettings settings) => [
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
  ];

  Widget _layoutSection(ReaderSettings settings) =>
      _ChoiceSection<ReaderLayout>(
        heading: ReaderSettingsForm.layoutHeading,
        choices: ReaderLayout.values,
        labelOf: (readerLayout) => readerLayout.label,
        selected: settings.layout,
        onSelected: (layout) => _change(settings.copyWith(layout: layout)),
      );

  List<Widget> _scaleSlider({
    required String heading,
    required double value,
    required double smallest,
    required double largest,
    required int steps,
    required ValueChanged<double> onPreview,
    required ValueChanged<double> onApply,
  }) => [
    Text(heading, style: Theme.of(context).textTheme.titleSmall),
    Slider(
      value: value.clamp(smallest, largest),
      min: smallest,
      max: largest,
      divisions: steps,
      label: ReaderSettingsForm.percentLabel(value),
      onChanged: onPreview,
      onChangeEnd: onApply,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ThemeSection(
          themeTimes: widget.themeTimes,
          selected: settings.themeChoice,
          onSelected: (themeChoice) =>
              _change(settings.copyWith(themeChoice: themeChoice)),
        ),
        if (widget.showsTextSettings) ..._fontSettings(settings),
        if (widget.showsLayout) _layoutSection(settings),
        if (widget.showsTextSettings)
          ..._scaleSlider(
            heading: ReaderSettingsForm.textSizeHeading,
            value: _previewedFontScale,
            smallest: ReaderSettingsForm.smallestFontScale,
            largest: ReaderSettingsForm.largestFontScale,
            steps: ReaderSettingsForm._fontScaleSteps,
            onPreview: _previewFontScale,
            onApply: _applyFontScale,
          ),
        if (widget.showsZoom)
          ..._scaleSlider(
            heading: ReaderSettingsForm.zoomHeading,
            value: _previewedZoom,
            smallest: ReaderSettingsForm.smallestZoom,
            largest: ReaderSettingsForm.largestZoom,
            steps: ReaderSettingsForm._zoomSteps,
            onPreview: _previewZoom,
            onApply: _applyZoom,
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

class _ThemeSection extends StatelessWidget {
  const _ThemeSection({
    required this.themeTimes,
    required this.selected,
    required this.onSelected,
  });

  static const _chipSpacing = 8.0;

  final ThemeTimes themeTimes;
  final ReaderThemeChoice selected;
  final ValueChanged<ReaderThemeChoice> onSelected;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(
        bottom: ReaderSettingsForm._sectionSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ReaderSettingsForm._headingSpacing,
        children: [
          Text(ReaderSettingsForm.themeHeading, style: textTheme.titleSmall),
          Wrap(
            spacing: _chipSpacing,
            runSpacing: _chipSpacing,
            children: [
              for (final themeChoice in ReaderThemeChoice.values)
                ChoiceChip(
                  avatar: _ThemeSwatch(themeChoice: themeChoice),
                  label: Text(themeChoice.label),
                  selected: themeChoice == selected,
                  showCheckmark: false,
                  onSelected: (_) => onSelected(themeChoice),
                ),
            ],
          ),
          if (selected.followsTimeOfDay)
            Text(
              ReaderSettingsForm.automaticThemeHint(
                themeTimes,
                (minutesAfterMidnight) =>
                    ClockTimeFormat.of(context, minutesAfterMidnight),
              ),
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.themeChoice});

  static const _borderWidth = 1.0;
  static const _sampleLetter = 'A';

  final ReaderThemeChoice themeChoice;

  @override
  Widget build(BuildContext context) {
    final fixedTheme = themeChoice.fixedTheme;
    if (fixedTheme == null) {
      return const Icon(Icons.schedule);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(fixedTheme.backgroundColorValue),
        border: Border.all(
          color: Color(fixedTheme.textColorValue),
          width: _borderWidth,
        ),
      ),
      child: Center(
        child: Text(
          _sampleLetter,
          style: TextStyle(color: Color(fixedTheme.textColorValue)),
        ),
      ),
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
