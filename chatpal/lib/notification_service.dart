import 'package:chatpal/user_data.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  late FlutterLocalNotificationsPlugin _localNotifications;

  Future<void> initialize() async {
    // Initialize local notifications
    _localNotifications = FlutterLocalNotificationsPlugin();

    // Android initialization
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS initialization
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    final settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(settings);

    // Request permissions
    await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      provisional: false,
      sound: true,
    );

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleMessage(message);
    });

    // Handle background messages
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleMessage(message);
    });

    // Handle terminated app launch
    RemoteMessage? initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }
  }

  void _handleMessage(RemoteMessage message) {
    // Handle the received message
    if (message.notification != null) {
      _showLocalNotification(
        title: message.notification!.title ?? 'ChatPal',
        body: message.notification!.body ?? '',
        payload: message.data.toString(),
      );
    }
  }

  /// Send a local notification immediately (for OTP)
  Future<void> showOTPNotification(String otp) async {
    await _showLocalNotification(
      title: 'ChatPal OTP',
      body: 'Your OTP is: $otp',
      payload: 'otp:$otp',
    );
  }

  /// Public helper to show an arbitrary alert notification from the app
  Future<void> showAlertNotification({
    required String title,
    required String body,
    String payload = '',
  }) async {
    await _showLocalNotification(title: title, body: body, payload: payload);
  }

  /// Show a local notification
  Future<void> _showLocalNotification({
    required String title,
    required String body,
    required String payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'chatpal_otp_channel',
      'OTP Notifications',
      channelDescription: 'Notifications for ChatPal OTP codes',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      DateTime.now().millisecond,
      title,
      body,
      notificationDetails,
      payload: payload,
    );
  }

  static Future<String?> getTrustedContact() async {
    try {
      print("🔍 Starting getTrustedContact...");

      final uid = UserData().phoneNumber;
      if (uid == null) {
        print("❌ No user logged in");
        return null;
      }
      print("✓ User ID: $uid");

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('settings')
          .doc('preferences')
          .get();

      if (!doc.exists) {
        print("❌ Document does not exist in Firestore");
        return null;
      }
      print("✓ Document exists");

      final phone = doc.data()?['trusted_contact_1'];

      if (phone == null) {
        print("❌ No trusted_contact_1 field found");
        return null;
      }

      print("✓ Found phone: $phone");

      // Save to SharedPreferences for native Android access
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('trusted_contact_1', phone);
      print("✓ Saved trusted contact to SharedPreferences: $phone");

      // Verify it was saved
      final saved = prefs.getString('trusted_contact_1');
      print("✓ Verification - Retrieved: $saved");

      return phone;
    } catch (e) {
      print("❌ Error fetching trusted contact: $e");
      return null;
    }
  }

  /// Get FCM token
  Future<String?> getToken() async {
    return await _fcm.getToken();
  }
}
