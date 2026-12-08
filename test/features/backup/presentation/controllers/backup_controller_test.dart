import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/backup/backup_providers.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/presentation/controllers/backup_controller.dart';
import 'package:lucerna/features/backup/presentation/controllers/backup_status.dart';

import '../../../../support/fake_app_closer.dart';
import '../../../../support/fake_backup_files.dart';
import '../../../../support/fake_library_backups.dart';

void main() {
  late FakeLibraryBackups backups;
  late FakeBackupFiles files;
  late FakeAppCloser appCloser;

  ProviderContainer createContainer() {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        libraryBackupsProvider.overrideWithValue(backups),
        backupFilesProvider.overrideWithValue(files),
        appCloserProvider.overrideWithValue(appCloser),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(backupControllerProvider, (_, _) {});

    return container;
  }

  BackupController controllerIn(ProviderContainer container) =>
      container.read(backupControllerProvider.notifier);

  setUp(() {
    backups = FakeLibraryBackups();
    files = FakeBackupFiles(pickedBackup: const [7, 7, 7]);
    appCloser = FakeAppCloser();
  });

  test('names the backup after the day it was made', () {
    expect(
      BackupController.fileNameFor(DateTime(2026, 3, 5)),
      'lucerna-backup-2026-03-05.zip',
    );
  });

  test('saves the backup where the reader chooses', () async {
    final ProviderContainer container = createContainer();

    await controllerIn(container).backUp();

    expect(
      files.savedBackups['lucerna-backup-2026-12-08.zip'],
      FakeLibraryBackups.backup,
    );
    expect(container.read(backupControllerProvider).step, BackupStep.backedUp);
  });

  test('says nothing when saving is cancelled', () async {
    files = FakeBackupFiles(isSaveCancelled: true);
    final ProviderContainer container = createContainer();

    await controllerIn(container).backUp();

    expect(container.read(backupControllerProvider).step, BackupStep.idle);
  });

  test('explains a backup that could not be made', () async {
    backups = FakeLibraryBackups(
      creationFailure: const FileSystemException('disk full'),
    );
    final ProviderContainer container = createContainer();

    await controllerIn(container).backUp();

    final BackupStatus status = container.read(backupControllerProvider);
    expect(status.step, BackupStep.failed);
    expect(status.failure, BackupController.backupFailedMessage);
  });

  test('prepares the picked backup, then closes the app', () async {
    final ProviderContainer container = createContainer();

    await controllerIn(container).restore();
    expect(
      container.read(backupControllerProvider).step,
      BackupStep.restoreReady,
    );
    await controllerIn(container).closeApp();

    expect(backups.preparedRestores, [
      [7, 7, 7],
    ]);
    expect(appCloser.isClosed, isTrue);
  });

  test('does nothing when no backup is picked', () async {
    files = FakeBackupFiles();
    final ProviderContainer container = createContainer();

    await controllerIn(container).restore();

    expect(backups.preparedRestores, isEmpty);
    expect(container.read(backupControllerProvider).step, BackupStep.idle);
  });

  test('explains why a backup cannot be restored', () async {
    backups = FakeLibraryBackups(
      restoreFailure: const BackupException.fromNewerApp(),
    );
    final ProviderContainer container = createContainer();

    await controllerIn(container).restore();

    final BackupStatus status = container.read(backupControllerProvider);
    expect(status.step, BackupStep.failed);
    expect(status.failure, const BackupException.fromNewerApp().message);
  });
}
