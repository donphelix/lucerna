import 'package:lucerna/features/settings/domain/interfaces/song_file_picker.dart';
import 'package:lucerna/features/settings/domain/models/picked_song.dart';

class FakeSongFilePicker implements SongFilePicker {
  FakeSongFilePicker([this.songToPick]);

  final PickedSong? songToPick;

  @override
  Future<PickedSong?> pickSong() async => songToPick;
}
