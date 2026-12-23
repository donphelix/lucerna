import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reminder_settings.dart';
import 'package:lucerna/features/reminder/reminder_providers.dart';

final reminderControllerProvider =
    AsyncNotifierProvider.autoDispose<ReminderController, ReminderSettings>(
      ReminderController.new,
    );

class ReminderController extends AsyncNotifier<ReminderSettings> {
  @override
  Future<ReminderSettings> build() =>
      ref.read(settingsRepositoryProvider).reminderSettings();

  Future<bool> setEnabled({required bool isEnabled}) async {
    final isAllowedToNotify =
        !isEnabled ||
        await ref.read(reminderSchedulerProvider).requestPermission();
    if (!isAllowedToNotify) {
      return false;
    }
    await _save((await future).copyWith(isEnabled: isEnabled));
    return true;
  }

  Future<void> setTime(int minutesAfterMidnight) async => _save(
    (await future).copyWith(minutesAfterMidnight: minutesAfterMidnight),
  );

  Future<void> setRemindsAgain({required bool remindsAgain}) async =>
      _save((await future).copyWith(remindsAgain: remindsAgain));

  Future<void> setRemindsFromMorning({
    required bool remindsFromMorning,
  }) async =>
      _save((await future).copyWith(remindsFromMorning: remindsFromMorning));

  Future<void> setMorningTime(int minutesAfterMidnight) async => _save(
    (await future).copyWith(morningMinutesAfterMidnight: minutesAfterMidnight),
  );

  Future<void> _save(ReminderSettings settings) async {
    state = AsyncData(settings);
    await ref.read(settingsRepositoryProvider).saveReminderSettings(settings);
    await ref.read(reminderRefresherProvider).refresh();
  }
}
