enum BackupStep { idle, backingUp, backedUp, restoring, restoreReady, failed }

class BackupStatus {
  const BackupStatus(this.step, {this.failure});

  const BackupStatus.idle() : this(BackupStep.idle);

  final BackupStep step;
  final String? failure;

  bool get isWorking =>
      step == BackupStep.backingUp || step == BackupStep.restoring;
}
