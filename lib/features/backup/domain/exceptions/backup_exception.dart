class BackupException implements Exception {
  const BackupException.notABackup()
    : message = 'This file is not a Lucerna backup.';

  const BackupException.fromNewerApp()
    : message =
          'This backup comes from a newer Lucerna. Update the app, then '
          'restore it.';

  const BackupException.damaged()
    : message = 'This backup is damaged or incomplete.';

  final String message;

  @override
  String toString() => message;
}
