abstract interface class SongPlayer {
  Stream<bool> get isPlayingChanges;

  Future<void> play(String filePath);

  Future<void> stop();
}
