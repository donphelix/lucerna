import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/reward_song/device/file_reward_song_library.dart';

void main() {
  late Directory songDirectory;
  late FileRewardSongLibrary library;

  setUp(() async {
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'lucerna_song_',
    );
    songDirectory = Directory('${temporaryDirectory.path}/reward_song');
    library = FileRewardSongLibrary(songDirectory);
    addTearDown(() => temporaryDirectory.delete(recursive: true));
  });

  final songBytes = Uint8List.fromList([1, 2, 3]);

  test('has no song at first', () async {
    expect(await library.current(), isNull);
  });

  test('keeps a copy of the chosen song, named after its file', () async {
    await library.replace(fileName: 'Victory Lap.mp3', bytes: songBytes);

    final rewardSong = (await library.current())!;
    expect(rewardSong.title, 'Victory Lap');
    expect(await File(rewardSong.filePath).readAsBytes(), songBytes);
  });

  test('keeps only the latest song', () async {
    await library.replace(fileName: 'First.mp3', bytes: songBytes);
    await library.replace(fileName: 'Second.ogg', bytes: songBytes);

    expect((await library.current())!.title, 'Second');
    expect(await songDirectory.list().length, 1);
  });

  test('forgets a removed song', () async {
    await library.replace(fileName: 'First.mp3', bytes: songBytes);

    await library.remove();

    expect(await library.current(), isNull);
  });
}
