// Layanan penjadwalan dan pembatalan notifikasi lokal pengingat tugas.
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';

// Singleton pengelola notifikasi lokal lintas platform menggunakan timezone perangkat.
class NotificationService {
  // Instance singleton dan konfigurasi channel notifikasi tugas.
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'tuntasin_task_reminders';
  static const String _channelName = 'Pengingat Tugas';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // Menginisialisasi zona waktu, izin notifikasi, dan channel Android/iOS.
  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      final tzInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzInfo.identifier));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(settings: settings);

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: 'Pengingat jadwal tugas Tuntasin',
          importance: Importance.high,
        ),
      );

      _initialized = true;
    } catch (e) {
      if (kDebugMode) print('Notification init error: $e');
    }
  }

  // Menghasilkan ID integer unik dari ID string tugas untuk notifikasi.
  int _idFor(String taskId) => taskId.hashCode & 0x7fffffff;

  // Menjadwalkan notifikasi pengingat sesuai tanggal dan jam tenggat tugas.
  Future<void> scheduleTaskReminder(Task task) async {
    if (!_initialized || task.dueDate == null || task.isCompleted) return;

    final d = task.dueDate!;
    final target = task.dueTimeMinutes != null
        ? DateTime(
            d.year,
            d.month,
            d.day,
            task.dueTimeMinutes! ~/ 60,
            task.dueTimeMinutes! % 60,
          )
        : d;

    final scheduled = tz.TZDateTime.from(target, tz.local);
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    try {
      await _plugin.zonedSchedule(
        id: _idFor(task.id),
        title: 'Pengingat Tugas',
        body: task.title,
        scheduledDate: scheduled,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      if (kDebugMode) print('Schedule notification error: $e');
    }
  }

  // Membatalkan notifikasi terjadwal untuk tugas tertentu.
  Future<void> cancelTaskReminder(String id) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _idFor(id));
    } catch (e) {
      if (kDebugMode) print('Cancel notification error: $e');
    }
  }

  // Membatalkan seluruh notifikasi pengingat yang sedang terjadwal.
  Future<void> cancelAll() async {
    if (!_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      if (kDebugMode) print('Cancel all notifications error: $e');
    }
  }
}
