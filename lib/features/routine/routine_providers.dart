import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/features/reader/reader_providers.dart';
import 'package:lucerna/features/routine/data/local_finished_book_counter.dart';
import 'package:lucerna/features/routine/data/local_session_repository.dart';
import 'package:lucerna/features/routine/data/session_tracker.dart';
import 'package:lucerna/features/routine/domain/finished_book_counter.dart';
import 'package:lucerna/features/routine/domain/session_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => LocalSessionRepository(ref.watch(databaseProvider)),
);

final finishedBookCounterProvider = Provider<FinishedBookCounter>(
  (ref) => LocalFinishedBookCounter(ref.watch(databaseProvider)),
);

final sessionTrackerProvider = Provider<SessionTracker>((ref) {
  final sessionTracker = SessionTracker(
    ref.watch(readerEventsProvider).stream,
    ref.watch(sessionRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  final appLifecycleListener = AppLifecycleListener(
    onHide: sessionTracker.pause,
    onShow: sessionTracker.resume,
  );
  ref.onDispose(() {
    appLifecycleListener.dispose();
    unawaited(sessionTracker.dispose());
  });
  return sessionTracker;
});
