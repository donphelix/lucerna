import 'package:lucerna/features/settings/domain/models/picked_song.dart';

abstract interface class SongFilePicker {
  Future<PickedSong?> pickSong();
}
