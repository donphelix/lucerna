import 'dart:typed_data';

import 'package:lucerna/features/backup/domain/interfaces/library_backups.dart';

class FakeLibraryBackups implements LibraryBackups {
  FakeLibraryBackups({this.creationFailure, this.restoreFailure});

  static final Uint8List backup = Uint8List.fromList([7, 7, 7]);

  final Exception? creationFailure;
  final Exception? restoreFailure;
  final List<List<int>> preparedRestores = [];

  @override
  Future<Uint8List> create() async {
    if (creationFailure case final Exception failure) {
      throw failure;
    }

    return backup;
  }

  @override
  Future<void> prepareRestore(Stream<List<int>> backup) async {
    if (restoreFailure case final Exception failure) {
      throw failure;
    }
    preparedRestores.add([
      for (final List<int> chunk in await backup.toList()) ...chunk,
    ]);
  }
}
