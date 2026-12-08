import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/backup/data/device/device_app_closer.dart';
import 'package:lucerna/features/backup/data/device/device_backup_files.dart';
import 'package:lucerna/features/backup/data/services/file_library_backups.dart';
import 'package:lucerna/features/backup/domain/interfaces/app_closer.dart';
import 'package:lucerna/features/backup/domain/interfaces/backup_files.dart';
import 'package:lucerna/features/backup/domain/interfaces/library_backups.dart';

final libraryBackupsProvider = Provider<LibraryBackups>(
  (ref) => FileLibraryBackups(
    ref.watch(databaseProvider),
    ref.watch(appFoldersProvider),
    ref.watch(clockProvider),
  ),
);

final backupFilesProvider = Provider<BackupFiles>(
  (ref) => const DeviceBackupFiles(),
);

final appCloserProvider = Provider<AppCloser>(
  (ref) => DeviceAppCloser(ref.watch(databaseProvider)),
);
