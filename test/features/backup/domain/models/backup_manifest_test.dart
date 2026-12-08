import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/domain/models/backup_manifest.dart';

void main() {
  test('is written and read back', () {
    final BackupManifest manifest = BackupManifest(
      schemaVersion: 5,
      createdAt: DateTime(2026, 12, 8, 7, 30),
    );

    final BackupManifest readBack = BackupManifest.fromJson(manifest.toJson());

    expect(readBack.schemaVersion, 5);
    expect(readBack.createdAt, DateTime(2026, 12, 8, 7, 30));
  });

  test('refuses a file written by another app', () {
    expect(
      () => BackupManifest.fromJson(const {
        'app': 'Another reader',
        'schemaVersion': 5,
        'createdAt': '2026-12-08T07:30:00.000',
      }),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => BackupManifest.fromJson(const {'app': BackupManifest.appName}),
      throwsA(isA<BackupException>()),
    );
  });
}
