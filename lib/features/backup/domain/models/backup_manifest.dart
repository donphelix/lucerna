import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';

class BackupManifest {
  const BackupManifest({required this.schemaVersion, required this.createdAt});

  factory BackupManifest.fromJson(Map<String, Object?> json) {
    final Object? schemaVersion = json[_schemaVersionKey];
    final Object? createdAt = json[_createdAtKey];
    if (json[_appKey] != appName ||
        schemaVersion is! int ||
        createdAt is! String) {
      throw const BackupException.notABackup();
    }
    final DateTime? creationTime = DateTime.tryParse(createdAt);
    if (creationTime == null) {
      throw const BackupException.notABackup();
    }
    return BackupManifest(
      schemaVersion: schemaVersion,
      createdAt: creationTime,
    );
  }

  static const fileName = 'lucerna_backup.json';
  static const appName = 'Lucerna';
  static const _appKey = 'app';
  static const _schemaVersionKey = 'schemaVersion';
  static const _createdAtKey = 'createdAt';

  final int schemaVersion;
  final DateTime createdAt;

  Map<String, Object> toJson() => {
    _appKey: appName,
    _schemaVersionKey: schemaVersion,
    _createdAtKey: createdAt.toIso8601String(),
  };
}
