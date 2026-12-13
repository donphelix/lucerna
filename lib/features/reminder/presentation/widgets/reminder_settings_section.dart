import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/presentation/controllers/reminder_controller.dart';

class ReminderSettingsSection extends ConsumerWidget {
  const ReminderSettingsSection({super.key});

  static const heading = 'Daily reminder';
  static const switchLabel = 'Remind me to read';
  static const switchHint =
      'Each day until the goal is reached. If you stop reading, they come '
      'less often, then pause after two weeks.';
  static const remindAgainLabel = 'Remind me again later';
  static const remindAgainHint =
      '3 hours later, by 22:30 at the latest, if the goal is still not '
      'reached. It warns you when your streak is at risk.';
  static const timeLabel = 'Time';
  static const permissionDeniedMessage =
      'Allow notifications for Lucerna to get the reminder.';
  static const failedMessage = 'Could not set the reminder.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final controller = ref.read(reminderControllerProvider.notifier);
    return switch (ref.watch(reminderControllerProvider)) {
      AsyncData(value: final settings) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: textTheme.titleLarge),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(switchLabel),
            subtitle: const Text(switchHint),
            value: settings.isEnabled,
            onChanged: (isEnabled) =>
                _setEnabled(context, controller, isEnabled: isEnabled),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: settings.isEnabled,
            title: const Text(timeLabel),
            trailing: Text(
              _timeOfDayOf(settings).format(context),
              style: textTheme.titleMedium,
            ),
            onTap: () => _pickTime(context, controller, settings),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(remindAgainLabel),
            subtitle: const Text(remindAgainHint),
            value: settings.remindsAgain,
            onChanged: settings.isEnabled
                ? (remindsAgain) =>
                      controller.setRemindsAgain(remindsAgain: remindsAgain)
                : null,
          ),
        ],
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Future<void> _setEnabled(
    BuildContext context,
    ReminderController controller, {
    required bool isEnabled,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final wasChanged = await controller.setEnabled(isEnabled: isEnabled);
      if (!wasChanged) {
        _showMessage(messenger, permissionDeniedMessage);
      }
    } on Exception {
      _showMessage(messenger, failedMessage);
    }
  }

  static void _showMessage(ScaffoldMessengerState messenger, String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pickTime(
    BuildContext context,
    ReminderController controller,
    ReminderSettings settings,
  ) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _timeOfDayOf(settings),
    );
    if (pickedTime == null) {
      return;
    }
    await controller.setTime(
      pickedTime.hour * TimeOfDay.minutesPerHour + pickedTime.minute,
    );
  }

  static TimeOfDay _timeOfDayOf(ReminderSettings settings) =>
      TimeOfDay(hour: settings.hour, minute: settings.minute);
}
