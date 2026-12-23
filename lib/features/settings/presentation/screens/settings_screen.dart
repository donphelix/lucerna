import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/core/widgets/centred_content.dart';
import 'package:lucerna/core/widgets/reader_settings_form.dart';
import 'package:lucerna/features/backup/presentation/widgets/backup_section.dart';
import 'package:lucerna/features/reminder/presentation/widgets/reminder_settings_section.dart';
import 'package:lucerna/features/settings/presentation/controllers/settings_controller.dart';
import 'package:lucerna/features/settings/presentation/controllers/theme_times_controller.dart';
import 'package:lucerna/features/settings/presentation/widgets/reward_song_section.dart';
import 'package:lucerna/features/settings/presentation/widgets/theme_times_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const title = 'Settings';
  static const readingHeading = 'Reading';
  static const readingHint =
      'Used for every book. You can also change these '
      'while reading from the Display button.';
  static const maximumContentWidth = 640.0;
  static const _padding = EdgeInsets.fromLTRB(24, 8, 24, 24);
  static const _hintSpacing = 24.0;
  static const _sectionSpacing = 32.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerSettings = ref.watch(settingsControllerProvider);
    final ThemeTimes themeTimes =
        ref.watch(themeTimesControllerProvider).value ?? const ThemeTimes();
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: switch (readerSettings) {
        AsyncData(value: final settings) => CentredContent(
          maximumWidth: maximumContentWidth,
          padding: _padding,
          builder: (context, contentPadding) => ListView(
            padding: contentPadding,
            children: [
              const ReminderSettingsSection(),
              const SizedBox(height: _sectionSpacing),
              const RewardSongSection(),
              const SizedBox(height: _sectionSpacing),
              Text(readingHeading, style: textTheme.titleLarge),
              Text(readingHint, style: textTheme.bodySmall),
              const SizedBox(height: _hintSpacing),
              ReaderSettingsForm(
                settings: settings,
                themeTimes: themeTimes,
                onSettingsChanged: ref
                    .read(settingsControllerProvider.notifier)
                    .updateReaderSettings,
              ),
              const SizedBox(height: _sectionSpacing),
              const ThemeTimesSection(),
              const SizedBox(height: _sectionSpacing),
              const BackupSection(),
            ],
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
