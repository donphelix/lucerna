import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/backup/backup_providers.dart';
import 'package:lucerna/features/backup/domain/exceptions/backup_exception.dart';
import 'package:lucerna/features/backup/presentation/widgets/backup_section.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/fake_app_closer.dart';
import '../../../../support/fake_backup_files.dart';
import '../../../../support/fake_library_backups.dart';

void main() {
  late FakeLibraryBackups backups;
  late FakeBackupFiles files;
  late FakeAppCloser appCloser;

  Future<void> pumpSection(WidgetTester tester) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryBackupsProvider.overrideWithValue(backups),
        backupFilesProvider.overrideWithValue(files),
        appCloserProvider.overrideWithValue(appCloser),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 8, 7)),
      ],
      child: const MaterialApp(home: Scaffold(body: BackupSection())),
    ),
  );

  setUp(() {
    backups = FakeLibraryBackups();
    files = FakeBackupFiles(pickedBackup: const [7, 7, 7]);
    appCloser = FakeAppCloser();
  });

  testWidgets('backs up the library and says so', (tester) async {
    await pumpSection(tester);

    await tester.tap(find.text(BackupSection.backUpLabel));
    await tester.pumpAndSettle();

    expect(files.savedBackups, hasLength(1));
    expect(find.text(BackupSection.backedUpMessage), findsOneWidget);
  });

  testWidgets('asks before replacing the library and keeps it on cancel', (
    tester,
  ) async {
    await pumpSection(tester);

    await tester.tap(find.text(BackupSection.restoreLabel));
    await tester.pumpAndSettle();
    expect(find.text(BackupSection.confirmRestoreTitle), findsOneWidget);
    await tester.tap(find.text(BackupSection.cancelLabel));
    await tester.pumpAndSettle();

    expect(backups.preparedRestores, isEmpty);
  });

  testWidgets('restores a backup and closes the app to finish', (tester) async {
    await pumpSection(tester);

    await tester.tap(find.text(BackupSection.restoreLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BackupSection.replaceLabel));
    await tester.pumpAndSettle();
    expect(find.text(BackupSection.restoreReadyMessage), findsOneWidget);
    await tester.tap(find.text(BackupSection.closeAppLabel));
    await tester.pumpAndSettle();

    expect(backups.preparedRestores, hasLength(1));
    expect(appCloser.isClosed, isTrue);
  });

  testWidgets('shows why a backup cannot be restored', (tester) async {
    backups = FakeLibraryBackups(
      restoreFailure: const BackupException.notABackup(),
    );
    await pumpSection(tester);

    await tester.tap(find.text(BackupSection.restoreLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BackupSection.replaceLabel));
    await tester.pumpAndSettle();

    expect(
      find.text(const BackupException.notABackup().message),
      findsOneWidget,
    );
    expect(find.text(BackupSection.restoreReadyMessage), findsNothing);
  });
}
