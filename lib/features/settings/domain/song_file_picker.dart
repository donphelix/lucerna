import 'package:lucerna/features/settings/domain/picked_song.dart';

abstract interface class SongFilePicker {
  Future<PickedSong?> pickSong();
}
