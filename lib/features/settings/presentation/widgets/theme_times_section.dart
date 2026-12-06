import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/clock_time_format.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';
import 'package:lucerna/features/settings/presentation/controllers/theme_times_controller.dart';

class ThemeTimesSection extends ConsumerWidget {
  const ThemeTimesSection({super.key});

  static const heading = 'Automatic theme times';
  static const hint =
      'When the Automatic theme switches. Set them to your sunrise and '
      'sunset.';
  static const restoreDefaultsLabel = 'Restore default times';

  static String startLabel(ReaderTheme theme) => '${theme.label} from';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ThemeTimesController controller = ref.read(
      themeTimesControllerProvider.notifier,
    );
    return switch (ref.watch(themeTimesControllerProvider)) {
      AsyncData(value: final themeTimes) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: textTheme.titleLarge),
          Text(hint, style: textTheme.bodySmall),
          for (final ReaderTheme theme in ThemeTimes.scheduledThemes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(startLabel(theme)),
              trailing: Text(
                ClockTimeFormat.of(context, themeTimes.startOf(theme)),
                style: textTheme.titleMedium,
              ),
              onTap: () => _pickStart(context, controller, themeTimes, theme),
            ),
          if (!themeTimes.isDefault)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.restart_alt),
                label: const Text(restoreDefaultsLabel),
                onPressed: controller.restoreDefaults,
              ),
            ),
        ],
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Future<void> _pickStart(
    BuildContext context,
    ThemeTimesController controller,
    ThemeTimes themeTimes,
    ReaderTheme theme,
  ) async {
    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: ClockTimeFormat.timeOfDayOf(themeTimes.startOf(theme)),
    );
    if (pickedTime == null) {
      return;
    }
    await controller.setStart(
      theme,
      ClockTimeFormat.minutesAfterMidnightOf(pickedTime),
    );
  }
}
