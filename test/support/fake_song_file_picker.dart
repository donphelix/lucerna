import 'package:lucerna/features/settings/domain/picked_song.dart';
import 'package:lucerna/features/settings/domain/song_file_picker.dart';

class FakeSongFilePicker implements SongFilePicker {
  FakeSongFilePicker([this.songToPick]);

  final PickedSong? songToPick;

  @override
  Future<PickedSong?> pickSong() async => songToPick;
}
