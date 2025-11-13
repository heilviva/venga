import 'package:timezone/timezone.dart' show TZDateTime, local;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    await _plugin.initialize(initSettings);
  }

  static Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final time = TimeOfDay(hour, minute, 0);
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfTime(time),
      const NotificationDetails(
        android: AndroidNotificationDetails('venga_daily', 'Venga Daily', importance: Importance.max, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  // Отменить уведомление по id
  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  // Отменить все уведомления
  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

// Helper for time-of-day scheduling
TZDateTime _nextInstanceOfTime(TimeOfDay time) {
  final now = TZDateTime.now(local);
  var scheduled = TZDateTime(local, now.year, now.month, now.day, time.hour, time.minute);
  if (scheduled.isBefore(now)) {
    scheduled = scheduled.add(const Duration(days: 1));
  }
  return scheduled;
}

class TimeOfDay {
  final int hour;
  final int minute;
  final int second;
  const TimeOfDay(this.hour, this.minute, this.second);
}

Future<void> ensureTimeZonesInitialized() async {
  tz.initializeTimeZones();
}


