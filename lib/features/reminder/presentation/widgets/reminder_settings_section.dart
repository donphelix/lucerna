import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/features/reminder/presentation/controllers/reminder_controller.dart';

class ReminderSettingsSection extends ConsumerWidget {
  const ReminderSettingsSection({super.key});

  static const heading = 'Reading reminders';
  static const switchLabel = 'Remind me to read';
  static const switchHint =
      'Each day until the goal is reached. If you stop reading, they come '
      'less often, then pause after two weeks.';
  static const remindAgainLabel = 'Remind me again later';
  static const remindAgainHint =
      '3 hours later, by 22:30 at the latest, if the goal is still not '
      'reached. It warns you when your streak is at risk.';
  static const fromMorningLabel = 'Start in the morning';
  static const fromMorningHint =
      'A quote about reading in the morning, and another halfway to the main '
      'reminder. They stop for the day once the goal is reached.';
  static const morningTimeLabel = 'Morning time';
  static const timeLabel = 'Main reminder time';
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
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(fromMorningLabel),
            subtitle: const Text(fromMorningHint),
            value: settings.remindsFromMorning,
            onChanged: settings.isEnabled
                ? (remindsFromMorning) => controller.setRemindsFromMorning(
                    remindsFromMorning: remindsFromMorning,
                  )
                : null,
          ),
          _timeTile(
            context,
            label: morningTimeLabel,
            minutesAfterMidnight: settings.morningMinutesAfterMidnight,
            isEnabled: settings.isEnabled && settings.remindsFromMorning,
            onPicked: controller.setMorningTime,
          ),
          _timeTile(
            context,
            label: timeLabel,
            minutesAfterMidnight: settings.minutesAfterMidnight,
            isEnabled: settings.isEnabled,
            onPicked: controller.setTime,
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

  static Widget _timeTile(
    BuildContext context, {
    required String label,
    required int minutesAfterMidnight,
    required bool isEnabled,
    required Future<void> Function(int minutesAfterMidnight) onPicked,
  }) {
    final TimeOfDay time = TimeOfDay(
      hour: minutesAfterMidnight ~/ TimeOfDay.minutesPerHour,
      minute: minutesAfterMidnight % TimeOfDay.minutesPerHour,
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: isEnabled,
      title: Text(label),
      trailing: Text(
        time.format(context),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      onTap: () => _pickTime(context, time, onPicked),
    );
  }

  static Future<void> _pickTime(
    BuildContext context,
    TimeOfDay initialTime,
    Future<void> Function(int minutesAfterMidnight) onPicked,
  ) async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (pickedTime == null) {
      return;
    }
    await onPicked(
      pickedTime.hour * TimeOfDay.minutesPerHour + pickedTime.minute,
    );
  }
}
