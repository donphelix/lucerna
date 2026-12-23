import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reminder/data/device/local_notification_reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timeZoneChannel = MethodChannel('flutter_timezone');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> notificationCalls;
  late bool isPermissionGranted;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    MacOSFlutterLocalNotificationsPlugin.registerWith();
    notificationCalls = [];
    isPermissionGranted = true;
    messenger.setMockMethodCallHandler(notificationsChannel, (call) async {
      notificationCalls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'requestPermissions' => isPermissionGranted,
        _ => null,
      };
    });
    messenger.setMockMethodCallHandler(
      timeZoneChannel,
      (call) async => 'Africa/Nairobi',
    );
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(notificationsChannel, null);
    messenger.setMockMethodCallHandler(timeZoneChannel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('starts on a Mac without asking for permission', () async {
    await LocalNotificationReminders().replaceScheduledReminders(const []);

    final initialization = notificationCalls.firstWhere(
      (call) => call.method == 'initialize',
    );
    expect(
      initialization.arguments,
      allOf(
        containsPair('requestAlertPermission', false),
        containsPair('requestSoundPermission', false),
        containsPair('requestBadgePermission', false),
      ),
    );
    expect(
      notificationCalls.map((call) => call.method),
      isNot(contains('requestPermissions')),
    );
  });

  test('asks for permission on a Mac and returns the answer', () async {
    final reminders = LocalNotificationReminders();
    expect(await reminders.requestPermission(), isTrue);

    isPermissionGranted = false;
    expect(await reminders.requestPermission(), isFalse);
  });
}
