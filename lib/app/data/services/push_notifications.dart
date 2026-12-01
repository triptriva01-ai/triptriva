import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show DartPluginRegistrant;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../../../firebase_options.dart';
import '../../routes/admin_guard.dart';
import '../../routes/app_pages.dart';
import '../providers/token_store.dart';
import 'app_mode.dart';
import 'auth_service.dart';

/// Phone notifications: Firebase Cloud Messaging plus the Android channels
/// they are shown on.
///
/// - Every in-app notification the server creates is also pushed here.
/// - A partner's **new booking** is an alarm: on Android it is shown on the
///   "New bookings" channel — maximum importance, the booking chime, vibration,
///   on the lock screen, and it keeps ringing until tapped or swiped away. On
///   iPhone it is a time-sensitive alert with sound.
/// - Tapping one opens the booking (traveller) or reservations (partner).
///
/// Does nothing until Firebase is configured in `lib/firebase_options.dart`.
abstract final class PushNotifications {
  static const generalChannelId = 'general';
  /// Android channels can't be changed once created, so the alarm sound's
  /// audio type lives in a new channel id; the first one is deleted.
  static const bookingChannelId = 'booking_alarm';
  static const _oldBookingChannelId = 'new_bookings';

  static final _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static String? _token;
  static Map<String, dynamic>? _pendingTap;

  /// The device token registered with the server; sent on logout so the
  /// server stops pushing to this phone.
  static String? get token => _token;

  static bool get isAvailable => _ready;

  /// Called once from main(), before runApp.
  static Future<void> init() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final options = FirebaseConfig.currentPlatform;
    if (options == null) {
      Get.log('Phone notifications are off: Firebase is not configured.');
      return;
    }
    try {
      await Firebase.initializeApp(options: options);
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await _initLocal(onTap: _onLocalTap);

      // iPhone: show alerts even while the app is open.
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );

      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _open(m.data));
      FirebaseMessaging.instance.onTokenRefresh.listen(_sendToken);

      // Opened from a notification while the app was closed.
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _pendingTap = initial.data;
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _pendingTap = _decode(launch?.notificationResponse?.payload);
      }

      _ready = true;
    } catch (error) {
      Get.log('Phone notifications failed to start: $error');
    }
  }

  /// After sign-in or a restored session: ask permission (only while
  /// undecided) and register this phone with the server.
  static Future<void> registerDevice() async {
    if (!_ready) return;
    try {
      final settings = await FirebaseMessaging.instance.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      if (Platform.isIOS) {
        // The FCM token needs the APNs token first; it can lag a moment.
        for (var i = 0; i < 5; i++) {
          if (await FirebaseMessaging.instance.getAPNSToken() != null) break;
          await Future<void>.delayed(const Duration(seconds: 1));
        }
      }
      await _sendToken(await FirebaseMessaging.instance.getToken());
    } catch (error) {
      Get.log('Registering for phone notifications failed: $error');
    }
  }

  /// On logout: this phone stops receiving the account's notifications.
  static Future<void> forgetDevice() async {
    if (!_ready) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (error) {
      Get.log('Dropping the notification token failed: $error');
    }
    _token = null;
  }

  /// Opens what a notification tapped before the app was ready points at.
  /// Called once the first screen is shown.
  static void openPendingTap() {
    final data = _pendingTap;
    _pendingTap = null;
    if (data != null) _open(data);
  }

  static Future<void> _sendToken(String? token) async {
    if (token == null || token.isEmpty) return;
    if (!Get.isRegistered<TokenStore>() || !Get.find<TokenStore>().isLoggedIn) {
      return;
    }
    try {
      await Get.find<AuthService>().registerDeviceToken(token);
      _token = token;
    } catch (error) {
      Get.log('Sending the notification token failed: $error');
    }
  }

  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    // iPhone shows it itself (see setForegroundNotificationPresentationOptions).
    if (Platform.isIOS) return;
    await showFromData(message.data, fallback: message.notification);
  }

  static void _onLocalTap(NotificationResponse response) {
    final data = _decode(response.payload);
    if (data != null) _open(data);
  }

  static Map<String, dynamic>? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final value = jsonDecode(payload);
      return value is Map ? value.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  /// Where a tapped notification leads.
  static void _open(Map<String, dynamic> data) {
    if (!Get.isRegistered<TokenStore>() || !Get.find<TokenStore>().isLoggedIn) {
      return;
    }
    final targetType = '${data['targetType'] ?? ''}';
    final targetId = '${data['targetId'] ?? ''}';

    if (AdminSession.isAdmin) {
      Get.toNamed(switch (targetType) {
        'support_query' => Routes.ADMIN_SUPPORT,
        'partner_application' => Routes.ADMIN_PARTNER_APPLICATIONS,
        _ => Routes.ADMIN_REVENUE,
      });
      return;
    }

    if (AppMode.isPartner) {
      Get.toNamed(
        targetType == 'booking'
            ? Routes.PARTNER_DASHBOARD
            : Routes.PARTNER_NOTIFICATIONS,
      );
      return;
    }
    if (targetType == 'booking' && targetId.isNotEmpty) {
      Get.toNamed(Routes.BOOKING_DETAIL, arguments: targetId);
    } else {
      Get.toNamed(Routes.NOTIFICATIONS);
    }
  }

  // ── Shown by the app (foreground on Android, and alarms always) ──

  static Future<void> _initLocal({
    DidReceiveNotificationResponseCallback? onTap,
  }) async {
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: onTap,
    );
    final android = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        generalChannelId,
        'Notifications',
        description: 'Booking updates, payouts and offers.',
        importance: Importance.high,
      ),
    );
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        bookingChannelId,
        'New bookings',
        description: 'Rings when a guest books one of your listings.',
        importance: Importance.max,
        sound: const RawResourceAndroidNotificationSound('booking_alert'),
        // Plays on the alarm volume, so it is heard even with the phone on
        // silent (Do Not Disturb still applies).
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 600, 300, 600, 300, 600]),
        enableLights: true,
        ledColor: const Color(0xFF1F7A63),
      ),
    );
    await android?.deleteNotificationChannel(_oldBookingChannelId);
  }

  /// Shows a pushed notification. Alarms ring until the partner touches them.
  static Future<void> showFromData(
    Map<String, dynamic> data, {
    RemoteNotification? fallback,
  }) async {
    final title = '${data['title'] ?? fallback?.title ?? ''}';
    final body = '${data['body'] ?? fallback?.body ?? ''}';
    if (title.isEmpty && body.isEmpty) return;
    final alarm = data['alarm'] == 'true';
    final id = '${data['notificationId'] ?? DateTime.now().microsecondsSinceEpoch}'
        .hashCode;

    final android = alarm
        ? AndroidNotificationDetails(
            bookingChannelId,
            'New bookings',
            channelDescription: 'Rings when a guest books one of your listings.',
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            visibility: NotificationVisibility.public,
            sound: const RawResourceAndroidNotificationSound('booking_alert'),
            audioAttributesUsage: AudioAttributesUsage.alarm,
            color: const Color(0xFF1F7A63),
            ticker: title,
            // FLAG_INSISTENT: the sound repeats until the notification is
            // opened or dismissed — like an alarm.
            additionalFlags: Int32List.fromList([4]),
            styleInformation: BigTextStyleInformation(body),
          )
        : AndroidNotificationDetails(
            generalChannelId,
            'Notifications',
            channelDescription: 'Booking updates, payouts and offers.',
            importance: Importance.high,
            priority: Priority.high,
            color: const Color(0xFF1F7A63),
            styleInformation: BigTextStyleInformation(body),
          );

    await _local.show(
      id,
      title,
      body,
      NotificationDetails(
        android: android,
        iOS: const DarwinNotificationDetails(presentSound: true),
      ),
      payload: jsonEncode(data),
    );
  }

  /// For the background handler (its own isolate): channels and plugin, no tap handler.
  static Future<void> initForBackground() => _initLocal();
}

/// Runs in a background isolate when a push arrives while the app is in the
/// background or closed. Android shows ordinary notifications itself; alarms
/// arrive as data only, so the app draws them with the ringing channel.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  if (message.data['alarm'] != 'true' || !Platform.isAndroid) return;
  final options = FirebaseConfig.currentPlatform;
  if (options == null) return;
  try {
    // Plugins (local notifications) in this isolate.
    DartPluginRegistrant.ensureInitialized();
    await Firebase.initializeApp(options: options);
    await PushNotifications.initForBackground();
    await PushNotifications.showFromData(message.data);
  } catch (error) {
    if (kDebugMode) debugPrint('Background notification failed: $error');
  }
}
