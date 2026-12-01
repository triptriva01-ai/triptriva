import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:timezone/timezone.dart' as tz;

/// Reminders the traveller sets on a booking ("remind me"): a notification
/// on this phone at 9 am the day before the trip, or — when that's already
/// past — 2 hours before it starts.
///
/// Scheduled with the phone's own notifications, so it works offline and
/// with the app closed. Which bookings have one is remembered in a small
/// file, so the bell shows the right state next time.
abstract final class TripReminders {
  static const _channelId = 'trip_reminders';
  static const _fileName = 'trip_reminders.json';

  static final _local = FlutterLocalNotificationsPlugin();
  static bool _initialised = false;

  /// When the reminder for a trip starting at [startsAt] should ring; null if
  /// the trip is too close (or past) for one to make sense.
  static DateTime? reminderTime(DateTime startsAt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final dayBefore = DateTime(
      startsAt.year,
      startsAt.month,
      startsAt.day,
    ).subtract(const Duration(days: 1)).add(const Duration(hours: 9));
    if (dayBefore.isAfter(current)) return dayBefore;
    final twoHoursBefore = startsAt.subtract(const Duration(hours: 2));
    if (twoHoursBefore.isAfter(current.add(const Duration(minutes: 5)))) {
      return twoHoursBefore;
    }
    return null;
  }

  /// Whether a reminder is set for this booking.
  static Future<bool> isSet(String bookingId) async =>
      (await _read()).containsKey(bookingId);

  /// Schedules the reminder; returns when it will ring, or null if the trip
  /// is too close for one.
  static Future<DateTime?> set({
    required String bookingId,
    required String listingName,
    required DateTime startsAt,
  }) async {
    final at = reminderTime(startsAt);
    if (at == null) return null;
    await _ensureInitialised();

    final dayBefore = at.day != startsAt.day;
    final hour = startsAt.hour % 12 == 0 ? 12 : startsAt.hour % 12;
    final time =
        '$hour:${startsAt.minute.toString().padLeft(2, '0')} ${startsAt.hour < 12 ? 'am' : 'pm'}';

    await _local.zonedSchedule(
      _idFor(bookingId),
      dayBefore ? 'Your trip is tomorrow' : 'Your trip starts soon',
      dayBefore
          ? '$listingName — tomorrow at $time. Have your check-in code ready.'
          : '$listingName — today at $time. Have your check-in code ready.',
      // An absolute instant, so no time-zone database is needed.
      tz.TZDateTime.from(at, tz.UTC),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Trip reminders',
          channelDescription: 'Reminders you set for your bookings.',
          importance: Importance.high,
          priority: Priority.high,
          color: Color(0xFF1F7A63),
          icon: '@drawable/ic_notification',
        ),
        iOS: DarwinNotificationDetails(presentSound: true),
      ),
      // Inexact: needs no special alarm permission; a few minutes' drift is fine.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: jsonEncode({'targetType': 'booking', 'targetId': bookingId}),
    );

    final saved = await _read();
    saved[bookingId] = at.toIso8601String();
    await _write(saved);
    return at;
  }

  static Future<void> cancel(String bookingId) async {
    try {
      await _ensureInitialised();
      await _local.cancel(_idFor(bookingId));
    } catch (error) {
      Get.log('Cancelling the trip reminder failed: $error');
    }
    final saved = await _read();
    if (saved.remove(bookingId) != null) await _write(saved);
  }

  /// Distinct from push notification ids (those hash the notification id).
  static int _idFor(String bookingId) =>
      'reminder:$bookingId'.hashCode & 0x7fffffff;

  static Future<void> _ensureInitialised() async {
    if (_initialised) return;
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            'Trip reminders',
            description: 'Reminders you set for your bookings.',
            importance: Importance.high,
          ),
        );
    _initialised = true;
  }

  static Future<File> _file() async =>
      File('${(await getApplicationSupportDirectory()).path}/$_fileName');

  static Future<Map<String, String>> _read() async {
    try {
      final file = await _file();
      if (!await file.exists()) return {};
      final json = jsonDecode(await file.readAsString());
      if (json is! Map) return {};
      // Forget reminders whose time has passed.
      final now = DateTime.now();
      return {
        for (final entry in json.entries)
          if (DateTime.tryParse('${entry.value}')?.isAfter(now) ?? false)
            '${entry.key}': '${entry.value}',
      };
    } catch (_) {
      return {};
    }
  }

  static Future<void> _write(Map<String, String> saved) async {
    try {
      await (await _file()).writeAsString(jsonEncode(saved));
    } catch (error) {
      Get.log('Saving trip reminders failed: $error');
    }
  }
}
