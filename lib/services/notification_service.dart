import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/medicine.dart';

const String _keyExactAlarmsDenied = 'caremate_exact_alarms_denied';

/// Number of weeks of medicine reminders to schedule in advance so they fire
/// even when the app is closed or killed.
const int _medicineReminderWeeks = 4;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      final name = info.identifier;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      // Fallback: tz.local remains default (UTC) if platform timezone unavailable
    }
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onSelect,
    );
    _initialized = true;
  }

  /// Request notification permission (Android 13+). Call after init().
  static Future<bool> requestPermission() async {
    await init();
    if (Platform.isAndroid) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  static void _onSelect(NotificationResponse response) {
    // Could navigate to reminder or medicine screen
  }

  static Future<void> scheduleMedicineReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caremate_meds',
        'Medication Reminders',
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        await _markExactAlarmsDenied();
        // User has not granted exact alarm permission (Android 12+). Use inexact scheduling.
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      } else {
        rethrow;
      }
    }
  }

  static Future<void> _markExactAlarmsDenied() async {
    if (!Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyExactAlarmsDenied, true);
  }

  /// True on Android when the app has fallen back to inexact alarms (user can grant
  /// "Alarms & reminders" in app settings for more precise reminder times).
  static Future<bool> shouldPromptForExactAlarms() async {
    if (!Platform.isAndroid) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyExactAlarmsDenied) ?? false;
  }

  /// Schedule medicine reminder for a specific weekday. dayOfWeek: 1 = Monday, 7 = Sunday.
  /// Schedules the next occurrence of that weekday at hour:minute.
  static Future<void> scheduleMedicineReminderOnDay({
    required int id,
    required String title,
    required String body,
    required int dayOfWeek,
    required int hour,
    required int minute,
  }) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = _nextWeekdayAt(now, dayOfWeek, hour, minute);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caremate_meds',
        'Medication Reminders',
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _schedule(id, scheduled, title, body, details);
  }

  /// Next occurrence of weekday (1=Mon..7=Sun) at hour:minute in local time.
  static tz.TZDateTime _nextWeekdayAt(tz.TZDateTime from, int dayOfWeek, int hour, int minute) {
    var d = tz.TZDateTime(tz.local, from.year, from.month, from.day, hour, minute);
    int currentWeekday = from.weekday;
    int daysToAdd = dayOfWeek - currentWeekday;
    if (daysToAdd < 0) daysToAdd += 7;
    if (daysToAdd == 0 && d.isBefore(from)) daysToAdd = 7;
    d = d.add(Duration(days: daysToAdd));
    return d;
  }

  static Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id);
  }

  /// Cancel all scheduled notification reminders for a medicine (including multi-week IDs).
  static Future<void> cancelMedicineReminders(String? medicineId, List<int> daysOfWeek, List<dynamic> scheduleTimes, {int weeks = _medicineReminderWeeks}) async {
    if (medicineId == null) return;
    final baseId = medicineId.hashCode.abs() % 100000;
    final slotCount = scheduleTimes.length;
    for (final dayOfWeek in daysOfWeek) {
      for (int slotIndex = 0; slotIndex < slotCount; slotIndex++) {
        for (int week = 0; week < weeks; week++) {
          final id = baseId + (dayOfWeek - 1) * 100 + slotIndex * 10 + week * 5000;
          await _plugin.cancel(id);
        }
      }
    }
  }

  /// Schedules the next [weeks] occurrences for each (day, time) so reminders fire
  /// when the app is closed or killed. Call when adding/editing a medicine or on app open.
  static Future<void> scheduleMedicineRemindersUpcoming(Medicine m, {int weeks = _medicineReminderWeeks}) async {
    if (m.id == null || !m.isActive) return;
    await init();
    final baseId = m.id!.hashCode.abs() % 100000;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caremate_meds',
        'Medication Reminders',
        importance: Importance.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    final now = tz.TZDateTime.now(tz.local);
    int slotIndex = 0;
    for (final dayOfWeek in m.daysOfWeek) {
      for (final slot in m.scheduleTimes) {
        var scheduled = _nextWeekdayAt(now, dayOfWeek, slot.hour, slot.minute);
        for (int week = 0; week < weeks; week++) {
          final id = baseId + (dayOfWeek - 1) * 100 + slotIndex * 10 + week * 5000;
          await _schedule(
            id,
            scheduled,
            'CareMate reminder',
            'Time for ${m.name}',
            details,
          );
          scheduled = scheduled.add(const Duration(days: 7));
        }
        slotIndex++;
      }
    }
  }

  /// Reschedule all active medicine reminders (e.g. on app start). Ensures reminders
  /// keep firing when the app is closed. Call when user is logged in with [medicines].
  static Future<void> rescheduleAllMedicineReminders(List<Medicine> medicines) async {
    await init();
    for (final m in medicines) {
      await cancelMedicineReminders(m.id, m.daysOfWeek, m.scheduleTimes);
    }
    for (final m in medicines.where((m) => m.isActive)) {
      await scheduleMedicineRemindersUpcoming(m);
    }
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Smart notification: hydration reminder. Pass unique id per time slot (e.g. -100, -101, -102).
  static Future<void> scheduleHydrationReminder({
    required int id,
    required int hour,
    required int minute,
  }) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caremate_hydration',
        'Hydration Reminders',
        importance: Importance.defaultImportance,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _schedule(id, scheduled, 'Stay hydrated', 'Time for a glass of water', details);
  }

  /// Smart notification: exercise prompt.
  static Future<void> scheduleExerciseReminder({
    required int hour,
    required int minute,
  }) async {
    await init();
    const id = -110;
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'caremate_exercise',
        'Exercise Reminders',
        importance: Importance.defaultImportance,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _schedule(id, scheduled, 'Move a little', 'A short walk or stretch can help you feel better', details);
  }

  /// Enable daily health reminders: 3 hydration (10:00, 14:00, 18:00) + 1 exercise (9:00).
  static Future<void> enableHealthReminders() async {
    await scheduleHydrationReminder(id: -100, hour: 10, minute: 0);
    await scheduleHydrationReminder(id: -101, hour: 14, minute: 0);
    await scheduleHydrationReminder(id: -102, hour: 18, minute: 0);
    await scheduleExerciseReminder(hour: 9, minute: 0);
  }

  static Future<void> _schedule(
    int id,
    tz.TZDateTime scheduled,
    String title,
    String body,
    NotificationDetails details,
  ) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        await _markExactAlarmsDenied();
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      } else {
        rethrow;
      }
    }
  }

  /// Cancel health reminders (hydration & exercise).
  static Future<void> cancelHealthReminders() async {
    await _plugin.cancel(-100);
    await _plugin.cancel(-101);
    await _plugin.cancel(-102);
    await _plugin.cancel(-110);
  }
}
