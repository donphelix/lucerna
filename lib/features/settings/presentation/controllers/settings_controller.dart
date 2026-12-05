import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/settings/models/reader_settings.dart';

final settingsControllerProvider =
    AsyncNotifierProvider.autoDispose<SettingsController, ReaderSettings>(
      SettingsController.new,
    );

class SettingsController extends AsyncNotifier<ReaderSettings> {
  @override
  Future<ReaderSettings> build() =>
      ref.read(settingsRepositoryProvider).readerSettings();

  Future<void> updateReaderSettings(ReaderSettings settings) async {
    state = AsyncData(settings);
    await ref.read(settingsRepositoryProvider).saveReaderSettings(settings);
  }
}
