import 'dart:async';

import 'package:lucerna/features/reminder/domain/interfaces/reminder_scheduler.dart';
import 'package:lucerna/features/reminder/domain/interfaces/reminder_taps.dart';
import 'package:lucerna/features/reminder/domain/models/reminder.dart';

class FakeReminders implements ReminderScheduler, ReminderTaps {
  FakeReminders({this.isPermissionGranted = true});

  bool isPermissionGranted;
  int permissionRequestCount = 0;
  Exception? permissionFailure;
  List<Reminder> scheduledReminders = const [];
  int replaceCount = 0;
  final _tappedBookIds = StreamController<String>.broadcast();

  void tap(String bookId) => _tappedBookIds.add(bookId);

  @override
  Stream<String> get tappedBookIds => _tappedBookIds.stream;

  @override
  Future<bool> requestPermission() async {
    permissionRequestCount++;
    if (permissionFailure case final failure?) {
      throw failure;
    }
    return isPermissionGranted;
  }

  @override
  Future<void> replaceScheduledReminders(List<Reminder> reminders) async {
    replaceCount++;
    scheduledReminders = reminders;
  }
}
