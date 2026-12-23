import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as time_zone_data;
import 'package:timezone/timezone.dart' as time_zone;

import 'package:lucerna/features/reminder/domain/interfaces/reminder_scheduler.dart';
import 'package:lucerna/features/reminder/domain/interfaces/reminder_taps.dart';
import 'package:lucerna/features/reminder/domain/models/reminder.dart';

class LocalNotificationReminders implements ReminderScheduler, ReminderTaps {
  LocalNotificationReminders([FlutterLocalNotificationsPlugin? notifications])
    : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const _notificationIcon = '@drawable/ic_notification';
  static const _firstReminderId = 1;
  static const _channelId = 'reading_reminders';
  static const _channelName = 'Reading reminders';
  static const _channelDescription =
      'Reminders to reach your daily reading goal and keep your streak';
  static const _replacedChannelId = 'daily_reminder';

  static const _macSettingsThatAskForPermissionLater =
      DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

  static NotificationDetails _detailsFor(Reminder reminder) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          category: AndroidNotificationCategory.reminder,
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(reminder.message),
        ),
        macOS: const DarwinNotificationDetails(),
      );

  final FlutterLocalNotificationsPlugin _notifications;
  final _tappedBookIds = StreamController<String>.broadcast();
  late final Future<void> _ready = _initialize();

  @override
  Stream<String> get tappedBookIds async* {
    await _ready;
    final launchDetails = await _notifications
        .getNotificationAppLaunchDetails();
    final bookIdThatLaunchedApp =
        launchDetails?.didNotificationLaunchApp == true
        ? launchDetails?.notificationResponse?.payload
        : null;
    if (bookIdThatLaunchedApp != null) {
      yield bookIdThatLaunchedApp;
    }
    yield* _tappedBookIds.stream;
  }

  @override
  Future<bool> requestPermission() async {
    await _ready;
    final androidNotifications = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidNotifications != null) {
      return await androidNotifications.requestNotificationsPermission() ??
          false;
    }
    final macNotifications = _notifications
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >();
    if (macNotifications != null) {
      return await macNotifications.requestPermissions(
            alert: true,
            sound: true,
          ) ??
          false;
    }
    return true;
  }

  @override
  Future<void> replaceScheduledReminders(List<Reminder> reminders) async {
    await _ready;
    await _notifications.cancelAllPendingNotifications();
    for (final (index, reminder) in reminders.indexed) {
      await _notifications.zonedSchedule(
        id: _firstReminderId + index,
        scheduledDate: time_zone.TZDateTime.from(
          reminder.showAt,
          time_zone.local,
        ),
        notificationDetails: _detailsFor(reminder),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: reminder.title,
        body: reminder.message,
        payload: reminder.bookId,
      );
    }
  }

  Future<void> _initialize() async {
    time_zone_data.initializeTimeZones();
    await _useLocalTimeZoneWhenKnown();
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_notificationIcon),
        macOS: _macSettingsThatAskForPermissionLater,
      ),
      onDidReceiveNotificationResponse: _announceTap,
    );
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.deleteNotificationChannel(channelId: _replacedChannelId);
  }

  Future<void> _useLocalTimeZoneWhenKnown() async {
    final localTimeZone = await FlutterTimezone.getLocalTimezone();
    try {
      time_zone.setLocalLocation(
        time_zone.getLocation(localTimeZone.identifier),
      );
    } on time_zone.LocationNotFoundException {
      return _keepUniversalTimeWhichStillSchedulesTheRightInstant();
    }
  }

  static void _keepUniversalTimeWhichStillSchedulesTheRightInstant() {}

  void _announceTap(NotificationResponse tap) {
    final bookId = tap.payload;
    if (bookId != null) {
      _tappedBookIds.add(bookId);
    }
  }
}
