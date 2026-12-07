import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  /// Local notifications work on Android / iOS only (not in the browser).
  static bool get supported => !kIsWeb;

  static Future<void> init() async {
    if (!supported) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ));
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  static Future<void> _schedule(int id, String title, String body,
      DateTime when, NotificationDetails details) async {
    final at = tz.TZDateTime.from(when, tz.UTC);
    Future<void> go(AndroidScheduleMode mode) => _plugin.zonedSchedule(
          id, title, body, at, details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
    try {
      await go(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      try {
        await go(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (_) {}
    }
  }

  /// Pre-caches the next 7 days of Azan alerts (works offline).
  static Future<void> scheduleAzan(Coordinates c, CalculationParameters p) async {
    if (!supported) return;
    await _plugin.cancelAll();
    const details = NotificationDetails(
      android: AndroidNotificationDetails('azan', 'Azan',
          channelDescription: 'Prayer time alerts',
          importance: Importance.max,
          priority: Priority.high),
      iOS: DarwinNotificationDetails(presentSound: true),
    );
    final now = DateTime.now();
    for (var d = 0; d < 7; d++) {
      final pt = PrayerTimes(c, DateComponents.from(now.add(Duration(days: d))), p);
      final list = {
        'Fajr': pt.fajr,
        'Dhuhr': pt.dhuhr,
        'Asr': pt.asr,
        'Maghrib': pt.maghrib,
        'Isha': pt.isha,
      }.entries.toList();
      for (var k = 0; k < list.length; k++) {
        if (list[k].value.isBefore(now)) continue;
        await _schedule(d * 10 + k, 'Azan – ${list[k].key}',
            'It is time for ${list[k].key} prayer', list[k].value, details);
      }
    }
  }
}
