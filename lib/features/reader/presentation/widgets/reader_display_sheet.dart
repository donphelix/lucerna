import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';

class ReaderDisplaySheet extends StatefulWidget {
  const ReaderDisplaySheet({
    super.key,
    required this.initialSettings,
    required this.defaultSettings,
    required this.themeTimes,
    required this.onSettingsChanged,
    this.showsTextSettings = true,
    this.showsLayout = true,
    this.showsZoom = false,
  });

  static const _padding = EdgeInsets.fromLTRB(24, 0, 24, 16);

  static Future<void> show(
    BuildContext context, {
    required ReaderSettings initialSettings,
    required ReaderSettings defaultSettings,
    required ThemeTimes themeTimes,
    required ValueChanged<ReaderSettings> onSettingsChanged,
    bool showsTextSettings = true,
    bool showsLayout = true,
    bool showsZoom = false,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => ReaderDisplaySheet(
      initialSettings: initialSettings,
      defaultSettings: defaultSettings,
      themeTimes: themeTimes,
      onSettingsChanged: onSettingsChanged,
      showsTextSettings: showsTextSettings,
      showsLayout: showsLayout,
      showsZoom: showsZoom,
    ),
  );

  final ReaderSettings initialSettings;
  final ReaderSettings defaultSettings;
  final ThemeTimes themeTimes;
  final ValueChanged<ReaderSettings> onSettingsChanged;
  final bool showsTextSettings;
  final bool showsLayout;
  final bool showsZoom;

  @override
  State<ReaderDisplaySheet> createState() => _ReaderDisplaySheetState();
}

class _ReaderDisplaySheetState extends State<ReaderDisplaySheet> {
  late ReaderSettings _settings = widget.initialSettings;

  void _changeSettings(ReaderSettings changedSettings) {
    setState(() => _settings = changedSettings);
    widget.onSettingsChanged(changedSettings);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: ReaderDisplaySheet._padding,
      child: ReaderSettingsForm(
        settings: _settings,
        defaultSettings: widget.defaultSettings,
        themeTimes: widget.themeTimes,
        showsTextSettings: widget.showsTextSettings,
        showsLayout: widget.showsLayout,
        showsZoom: widget.showsZoom,
        onSettingsChanged: _changeSettings,
      ),
    ),
  );
}
