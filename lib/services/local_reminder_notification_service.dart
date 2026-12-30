
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class LocalReminderNotificationService {
  LocalReminderNotificationService._();

  static final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel channel =
  AndroidNotificationChannel(
    'petvision_notifications',
    'PetVision Notifications',
    description: 'Notifications for PetVision pet care reminders.',
    importance: Importance.max,
  );

  static bool _initialized = false;

  // =====================================================
  // INITIALIZE NOTIFICATION SERVICE
  // =====================================================

  static Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    try {
      tz_data.initializeTimeZones();

      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );

      await _notifications.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint(
            'PetVision reminder opened: ${response.payload}',
          );
        },
      );

      final android = _notifications
          .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      await android?.createNotificationChannel(channel);
      await android?.requestNotificationsPermission();
      await android?.requestExactAlarmsPermission();

      _initialized = true;

      debugPrint('PetVision reminder service initialized.');
    } catch (e, st) {
      debugPrint('Reminder initialization error: $e');
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  // =====================================================
  // NOTIFICATION ID
  // =====================================================

  static int _notificationId(String documentId) {
    var hash = 0;

    for (final unit in documentId.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }

    return hash == 0 ? 1 : hash;
  }

  // =====================================================
  // SCHEDULE NORMAL PET REMINDER
  // =====================================================

  static Future<void> schedule({
    required String documentId,
    required String title,
    required String body,
    required DateTime dueAt,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Scheduled reminders are supported on Android/iOS only.',
      );
    }

    await initialize();

    if (!dueAt.isAfter(DateTime.now())) {
      throw Exception('Reminder time must be in the future.');
    }

    final scheduledDate = tz.TZDateTime.from(dueAt, tz.local);

    await _notifications.zonedSchedule(
      id: _notificationId(documentId),
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'petvision_notifications',
          'PetVision Notifications',
          channelDescription:
          'Notifications for PetVision pet care reminders.',
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(''),
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: documentId,
    );

    debugPrint(
      'PetVision reminder scheduled: $title at $scheduledDate',
    );
  }

  // =====================================================
  // CONSULTATION TIME STARTED NOTIFICATION
  // =====================================================

  static Future<void> scheduleConsultationStarted({
    required String appointmentId,
    required DateTime appointmentDate,
    required String timeSlot,
  }) async {
    final match = RegExp(
      r'(\d{1,2}):(\d{2})\s*(AM|PM)?',
      caseSensitive: false,
    ).firstMatch(timeSlot.trim());

    if (match == null) {
      throw FormatException(
        'Invalid appointment time: $timeSlot',
      );
    }

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toUpperCase();

    if (period == 'PM' && hour < 12) {
      hour += 12;
    } else if (period == 'AM' && hour == 12) {
      hour = 0;
    }

    if (hour > 23 || minute > 59) {
      throw FormatException(
        'Invalid appointment time: $timeSlot',
      );
    }

    final consultationStart = DateTime(
      appointmentDate.year,
      appointmentDate.month,
      appointmentDate.day,
      hour,
      minute,
    );

    if (!consultationStart.isAfter(DateTime.now())) {
      debugPrint(
        'Consultation already started. No notification scheduled.',
      );
      return;
    }

    await schedule(
      documentId: 'consultation_started_$appointmentId',
      title: 'Consultation Time Started',
      body:
      'Your scheduled consultation with the veterinarian has started. You can now connect.',
      dueAt: consultationStart,
    );

    debugPrint(
      'Consultation notification scheduled for $appointmentId '
          'at $consultationStart',
    );
  }

  // =====================================================
  // CANCEL SINGLE NOTIFICATION
  // =====================================================

  static Future<void> cancel(String documentId) async {
    if (kIsWeb) return;

    await initialize();

    await _notifications.cancel(
      id: _notificationId(documentId),
    );
  }

  // =====================================================
  // CANCEL ALL NOTIFICATIONS
  // =====================================================

  static Future<void> cancelAll() async {
    if (kIsWeb) return;

    await initialize();
    await _notifications.cancelAll();
  }

  // =====================================================
  // GET PENDING NOTIFICATIONS
  // =====================================================

  static Future<List<PendingNotificationRequest>>
  getPendingReminders() async {
    if (kIsWeb) return [];

    await initialize();
    return _notifications.pendingNotificationRequests();
  }
}
