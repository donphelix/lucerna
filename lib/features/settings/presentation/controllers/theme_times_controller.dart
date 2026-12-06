import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/core/settings/models/theme_times.dart';

final themeTimesControllerProvider =
    AsyncNotifierProvider.autoDispose<ThemeTimesController, ThemeTimes>(
      ThemeTimesController.new,
    );

class ThemeTimesController extends AsyncNotifier<ThemeTimes> {
  @override
  Future<ThemeTimes> build() =>
      ref.read(settingsRepositoryProvider).themeTimes();

  Future<void> setStart(ReaderTheme theme, int minutesAfterMidnight) async {
    final ThemeTimes currentTimes = await future;
    await _save(currentTimes.withStart(theme, minutesAfterMidnight));
  }

  Future<void> restoreDefaults() => _save(const ThemeTimes());

  Future<void> _save(ThemeTimes times) async {
    state = AsyncData(times);
    await ref.read(settingsRepositoryProvider).saveThemeTimes(times);
  }
}
