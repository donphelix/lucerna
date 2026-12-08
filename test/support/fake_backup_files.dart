import 'dart:typed_data';

import 'package:lucerna/features/backup/domain/interfaces/backup_files.dart';

class FakeBackupFiles implements BackupFiles {
  FakeBackupFiles({this.isSaveCancelled = false, this.pickedBackup});

  final bool isSaveCancelled;
  final List<int>? pickedBackup;
  final Map<String, Uint8List> savedBackups = {};

  @override
  Future<bool> save(String fileName, Uint8List backup) async {
    if (isSaveCancelled) {
      return false;
    }
    savedBackups[fileName] = backup;

    return true;
  }

  @override
  Future<Stream<List<int>>?> pick() async {
    final List<int>? backup = pickedBackup;

    return backup == null ? null : Stream.value(backup);
  }
}
