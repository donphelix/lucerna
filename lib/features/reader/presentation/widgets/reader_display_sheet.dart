import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/reader_settings.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';

class ReaderDisplaySheet extends StatefulWidget {
  const ReaderDisplaySheet({
    super.key,
    required this.initialSettings,
    required this.onSettingsChanged,
  });

  static const _padding = EdgeInsets.fromLTRB(24, 0, 24, 16);

  static Future<void> show(
    BuildContext context, {
    required ReaderSettings initialSettings,
    required ValueChanged<ReaderSettings> onSettingsChanged,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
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
        onSettingsChanged: _changeSettings,
      ),
    ),
  );
}
