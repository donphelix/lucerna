import 'package:file_picker/file_picker.dart';

import 'package:lucerna/features/settings/domain/interfaces/song_file_picker.dart';
import 'package:lucerna/features/settings/domain/models/picked_song.dart';

class DeviceSongFilePicker implements SongFilePicker {
  const DeviceSongFilePicker();

  @override
  Future<PickedSong?> pickSong() async {
    final selectedFile = await FilePicker.pickFile(type: FileType.audio);
    if (selectedFile == null) {
      return null;
    }
    return PickedSong(
      fileName: selectedFile.name,
      bytes: await selectedFile.readAsBytes(),
    );
  }
}
