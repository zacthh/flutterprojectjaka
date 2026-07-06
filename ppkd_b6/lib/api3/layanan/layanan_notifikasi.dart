import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    // Default to Jakarta timezone, can be made dynamic based on user settings
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

    AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // Handle notification tap
      },
    );

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();

      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
        await androidImplementation.requestExactAlarmsPermission();
      }
    }
  }

  Future<void> scheduleDailyReminders() async {
    await requestPermissions();
    await cancelAllNotifications(); // Clear existing before scheduling

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int notificationId = 1;

    // Schedule reminders for the next 60 days
    for (int i = 0; i < 60; i++) {
      final date = today.add(Duration(days: i));

      // 1. Skip weekends (Saturday and Sunday)
      if (date.weekday == DateTime.saturday ||
          date.weekday == DateTime.sunday) {
        continue;
      }

      // 2. Skip public holidays (Tanggal Merah) and Cuti Bersama
      if (_isHoliday(date)) {
        continue;
      }

      // Schedule Check-In Reminder at 07:30 (if it's in the future)
      final checkInTime = DateTime(date.year, date.month, date.day, 7, 30);
      if (checkInTime.isAfter(now)) {
        await _scheduleNotificationAtDateTime(
          id: notificationId++,
          title: 'Waktunya Absen Masuk!',
          body: 'Jangan lupa melakukan absensi kehadiran pagi ini.',
          dateTime: checkInTime,
        );
      }

      // Schedule Check-Out Reminder at 15:30 (if it's in the future)
      final checkOutTime = DateTime(date.year, date.month, date.day, 15, 30);
      if (checkOutTime.isAfter(now)) {
        await _scheduleNotificationAtDateTime(
          id: notificationId++,
          title: 'Waktunya Absen Pulang!',
          body: 'Jam kerja telah usai. Jangan lupa absen pulang.',
          dateTime: checkOutTime,
        );
      }
    }
  }

  Future<void> _scheduleNotificationAtDateTime({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
  }) async {
    final tz.TZDateTime scheduledDate = tz.TZDateTime.from(dateTime, tz.local);
    await _flutterLocalNotificationsPlugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder_channel',
          'Daily Reminders',
          channelDescription: 'Pengingat absen harian',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      // matchDateTimeComponents is omitted for one-shot notifications
    );
  }

  bool _isHoliday(DateTime date) {
    // Exact holidays and cuti bersama for Indonesia in 2026
    if (date.year == 2026) {
      final month = date.month;
      final day = date.day;

      // Januari
      if (month == 1 && (day == 1 || day == 16)) return true;
      // Februari
      if (month == 2 && (day == 16 || day == 17)) return true;
      // Maret
      if (month == 3 && (day >= 18 && day <= 24)) {
        return true; // 18, 19, 20, 21, 22, 23, 24
      }
      // April
      if (month == 4 && (day == 3 || day == 5)) return true;
      // Mei
      if (month == 5 &&
          (day == 1 ||
              day == 14 ||
              day == 15 ||
              day == 27 ||
              day == 28 ||
              day == 31)) {
        return true;
      }
      // Juni
      if (month == 6 && (day == 1 || day == 16)) return true;
      // Agustus
      if (month == 8 && (day == 17 || day == 25)) return true;
      // Desember
      if (month == 12 && (day == 24 || day == 25)) return true;
    }
    return false;
  }

  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
  }
}
