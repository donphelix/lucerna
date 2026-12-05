import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/features/settings/data/device/device_song_file_picker.dart';
import 'package:lucerna/features/settings/domain/interfaces/song_file_picker.dart';

final songFilePickerProvider = Provider<SongFilePicker>(
  (ref) => const DeviceSongFilePicker(),
);
