import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/features/backup/presentation/controllers/backup_controller.dart';
import 'package:lucerna/features/backup/presentation/controllers/backup_status.dart';

class BackupSection extends ConsumerWidget {
  const BackupSection({super.key});

  static const heading = 'Back up and restore';
  static const hint =
      'Save your books, reading progress and routine to one file, or bring '
      'them back from one.';
  static const backUpLabel = 'Back up library';
  static const restoreLabel = 'Restore from backup';
  static const backingUpMessage = 'Making the backup…';
  static const restoringMessage = 'Reading the backup…';
  static const backedUpMessage = 'Backup saved.';
  static const confirmRestoreTitle = 'Replace this library?';
  static const confirmRestoreMessage =
      'The books, reading progress and routine in this app will be replaced '
      'by the ones in the backup.';
  static const cancelLabel = 'Cancel';
  static const replaceLabel = 'Replace';
  static const restoreReadyTitle = 'Backup ready';
  static const restoreReadyMessage =
      'Lucerna will close. Open it again to see the restored library.';
  static const closeAppLabel = 'Close Lucerna';
  static const _buttonSpacing = 8.0;
  static const _statusSpacing = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final BackupController controller = ref.read(
      backupControllerProvider.notifier,
    );
    final BackupStatus status = ref.watch(backupControllerProvider);
    ref.listen(backupControllerProvider, (_, BackupStatus changedStatus) {
      if (changedStatus.step == BackupStep.restoreReady) {
        unawaited(_showRestoreReady(context, controller));
      }
    });
    final String? statusMessage = _messageFor(status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(heading, style: textTheme.titleLarge),
        Text(hint, style: textTheme.bodySmall),
        const SizedBox(height: _statusSpacing),
        OverflowBar(
          spacing: _buttonSpacing,
          overflowSpacing: _buttonSpacing,
          children: [
            FilledButton.tonal(
              onPressed: status.isWorking ? null : controller.backUp,
              child: const Text(backUpLabel),
            ),
            OutlinedButton(
              onPressed: status.isWorking
                  ? null
                  : () => _confirmRestore(context, controller),
              child: const Text(restoreLabel),
            ),
          ],
        ),
        if (statusMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: _statusSpacing),
            child: Text(
              statusMessage,
              style: textTheme.bodyMedium?.copyWith(
                color: status.step == BackupStep.failed
                    ? Theme.of(context).colorScheme.error
                    : null,
              ),
            ),
          ),
      ],
    );
  }

  static String? _messageFor(BackupStatus status) => switch (status.step) {
    BackupStep.backingUp => backingUpMessage,
    BackupStep.restoring => restoringMessage,
    BackupStep.backedUp => backedUpMessage,
    BackupStep.failed => status.failure,
    BackupStep.idle || BackupStep.restoreReady => null,
  };

  Future<void> _confirmRestore(
    BuildContext context,
    BackupController controller,
  ) async {
    final bool? isConfirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(confirmRestoreTitle),
        content: const Text(confirmRestoreMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(replaceLabel),
          ),
        ],
      ),
    );
    if (isConfirmed ?? false) {
      await controller.restore();
    }
  }

  Future<void> _showRestoreReady(
    BuildContext context,
    BackupController controller,
  ) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text(restoreReadyTitle),
        content: const Text(restoreReadyMessage),
        actions: [
          FilledButton(
            onPressed: controller.closeApp,
            child: const Text(closeAppLabel),
          ),
        ],
      ),
    ),
  );
}
