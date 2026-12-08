import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/backup/backup_providers.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/presentation/controllers/backup_status.dart';

final backupControllerProvider =
    NotifierProvider.autoDispose<BackupController, BackupStatus>(
      BackupController.new,
    );

class BackupController extends Notifier<BackupStatus> {
  static const backupFailedMessage = 'Could not make the backup.';
  static const _fileNamePrefix = 'lucerna-backup';
  static const _fileExtension = 'zip';
  static const _twoDigits = 2;

  @override
  BackupStatus build() => const BackupStatus.idle();

  static String fileNameFor(DateTime date) =>
      '$_fileNamePrefix-${date.year}-${_padded(date.month)}-'
      '${_padded(date.day)}.$_fileExtension';

  static String _padded(int number) =>
      number.toString().padLeft(_twoDigits, '0');

  Future<void> backUp() async {
    state = const BackupStatus(BackupStep.backingUp);
    try {
      final Uint8List backup = await ref.read(libraryBackupsProvider).create();
      final bool isSaved = await ref
          .read(backupFilesProvider)
          .save(fileNameFor(ref.read(clockProvider)()), backup);
      if (ref.mounted) {
        state = BackupStatus(isSaved ? BackupStep.backedUp : BackupStep.idle);
      }
    } on Exception {
      if (ref.mounted) {
        state = const BackupStatus(
          BackupStep.failed,
          failure: backupFailedMessage,
        );
      }
    }
  }

  Future<void> restore() async {
    final Stream<List<int>>? backup = await ref
        .read(backupFilesProvider)
        .pick();
    if (backup == null || !ref.mounted) {
      return;
    }
    state = const BackupStatus(BackupStep.restoring);
    try {
      await ref.read(libraryBackupsProvider).prepareRestore(backup);
      if (ref.mounted) {
        state = const BackupStatus(BackupStep.restoreReady);
      }
    } on Exception catch (failure) {
      if (ref.mounted) {
        state = BackupStatus(
          BackupStep.failed,
          failure: failure is BackupException
              ? failure.message
              : const BackupException.damaged().message,
        );
      }
    }
  }

  Future<void> closeApp() => ref.read(appCloserProvider).close();
}
