import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:houseriteapp/Service/api_service.dart';

// Top-level function to handle background messages
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Handling a background message: ${message.messageId}');
  await NotificationService.handleNotificationPayload(message.data);
}

class NotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications = 
      FlutterLocalNotificationsPlugin();
  static final _secureStorage = const FlutterSecureStorage();

  // Notification sound constants
  static const String propertyAlertSound = 'property_alert';
  static const String messageAlertSound = 'message_alert';
  static const String defaultSound = 'default';

  static Future<void> initializeNotifications() async {
    try {
      // Request notification permissions
      await _requestNotificationPermissions();

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Set up foreground message handler
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Received foreground message: ${message.messageId}');
        _handleForegroundMessage(message);
      });

      // Set up background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Keep backend token in sync when FCM rotates device token
      _firebaseMessaging.onTokenRefresh.listen((newToken) async {
        await _secureStorage.write(key: 'fcm_token', value: newToken);
        try {
          final authToken = await ApiService.getValidToken();
          if (authToken != null && authToken.isNotEmpty) {
            await ApiService.registerFcmToken(fcmToken: newToken, token: authToken);
            debugPrint('✅ FCM token refresh synced to backend');
          }
        } catch (e) {
          debugPrint('⚠️ Failed to sync refreshed FCM token: $e');
        }
      });

      // Handle notification tap
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('Notification opened: ${message.messageId}');
        _handleNotificationTap(message);
      });

      debugPrint('✅ Notification service initialized');
    } catch (e) {
      debugPrint('❌ Error initializing notification service: $e');
    }
  }

  static Future<void> _requestNotificationPermissions() async {
    try {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: true,
        badge: true,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      debugPrint('Notification permissions: ${settings.authorizationStatus}');
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
    }
  }

  static Future<void> _initializeLocalNotifications() async {
    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      final DarwinInitializationSettings iOSSettings =
          DarwinInitializationSettings(
        requestSoundPermission: true,
        requestBadgePermission: true,
        requestAlertPermission: true,
        onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
      );

      final InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iOSSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onDidReceiveNotificationResponse,
      );

      // Create Android notification channels
      await _createAndroidNotificationChannels();

      debugPrint('✅ Local notifications initialized');
    } catch (e) {
      debugPrint('Error initializing local notifications: $e');
    }
  }

  static Future<void> _createAndroidNotificationChannels() async {
    try {
      final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
          FlutterLocalNotificationsPlugin();

      // Property alerts channel
      const AndroidNotificationChannel propertyChannel =
          AndroidNotificationChannel(
        'property_alerts',
        'Property Alerts',
        description: 'Notifications for new listings and property updates',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      );

      // Message alerts channel
      const AndroidNotificationChannel messageChannel =
          AndroidNotificationChannel(
        'message_alerts',
        'Message Alerts',
        description: 'Notifications for new messages and inquiries',
        importance: Importance.high,
        enableVibration: true,
        playSound: true,
      );

      // Newsletter channel
      const AndroidNotificationChannel newsletterChannel =
          AndroidNotificationChannel(
        'newsletter',
        'Newsletter',
        description: 'Weekly tips and market updates',
        importance: Importance.defaultImportance,
        enableVibration: false,
        playSound: true,
      );

      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(propertyChannel);

      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(messageChannel);

      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(newsletterChannel);

      debugPrint('✅ Android notification channels created');
    } catch (e) {
      debugPrint('Error creating notification channels: $e');
    }
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    try {
      final data = message.data;
      final title = message.notification?.title ?? 'HouseRite';
      final body = message.notification?.body ?? '';
      final notificationType = data['type'] ?? 'default';

      _showLocalNotification(
        title: title,
        body: body,
        payload: notificationType,
        sound: _getNotificationSound(notificationType),
      );
    } catch (e) {
      debugPrint('Error handling foreground message: $e');
    }
  }

  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
    String sound = 'default',
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        _getChannelId(payload ?? 'default'),
        payload ?? 'default',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(sound),
        enableVibration: true,
      );

      final iOSDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: true,
        sound: '$sound.aiff',
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iOSDetails,
      );

      await _localNotifications.show(
        DateTime.now().millisecond,
        title,
        body,
        notificationDetails,
        payload: payload,
      );

      debugPrint('✅ Local notification shown: $title');
    } catch (e) {
      debugPrint('Error showing local notification: $e');
    }
  }

  static String _getChannelId(String notificationType) {
    switch (notificationType) {
      case 'property_alert':
        return 'property_alerts';
      case 'message_alert':
        return 'message_alerts';
      case 'newsletter':
        return 'newsletter';
      default:
        return 'property_alerts';
    }
  }

  static String _getNotificationSound(String notificationType) {
    switch (notificationType) {
      case 'property_alert':
        return propertyAlertSound;
      case 'message_alert':
        return messageAlertSound;
      default:
        return defaultSound;
    }
  }

  static void _onDidReceiveLocalNotification(
    int id,
    String? title,
    String? body,
    String? payload,
  ) {
    debugPrint('Local notification tapped: $title');
    handleNotificationPayload({'type': payload});
  }

  static void _onDidReceiveNotificationResponse(
    NotificationResponse notificationResponse,
  ) {
    debugPrint('Notification response: ${notificationResponse.payload}');
    handleNotificationPayload({'type': notificationResponse.payload});
  }

  static void _handleNotificationTap(RemoteMessage message) {
    debugPrint('Handling notification tap from FCM');
    handleNotificationPayload(message.data);
  }

  static Future<void> handleNotificationPayload(
      Map<String, dynamic> data) async {
    try {
      final notificationType = data['type'] ?? 'default';
      debugPrint('Handling notification payload: $notificationType');

      // Handle different notification types
      switch (notificationType) {
        case 'property_alert':
          final propertyId = data['property_id'];
          // Navigate to property details
          debugPrint('Navigate to property: $propertyId');
          break;

        case 'message_alert':
          final conversationId = data['conversation_id'];
          // Navigate to messages
          debugPrint('Navigate to messages: $conversationId');
          break;

        case 'newsletter':
          // Navigate to home or featured section
          debugPrint('Navigate to home page');
          break;

        default:
          debugPrint('Unknown notification type: $notificationType');
      }
    } catch (e) {
      debugPrint('Error handling notification payload: $e');
    }
  }

  // Get FCM token and register with backend
  static Future<String?> registerDeviceToken({String? token}) async {
    try {
      final fcmToken = await _firebaseMessaging.getToken();
      debugPrint('FCM Token: $fcmToken');

      if (fcmToken != null) {
        // Save token locally
        await _secureStorage.write(key: 'fcm_token', value: fcmToken);

        // Send token to backend API endpoint when authenticated
        final authToken = token ?? await ApiService.getValidToken();
        if (authToken != null && authToken.isNotEmpty) {
          await ApiService.registerFcmToken(fcmToken: fcmToken, token: authToken);
        }

        debugPrint('✅ Device token registered');
      }

      return fcmToken;
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
      return null;
    }
  }

  // Update notification preferences on backend
  static Future<void> updateNotificationPreferences({
    required bool notificationsEnabled,
    required bool propertyAlertsEnabled,
    required bool messageAlertsEnabled,
    required bool newsletterEnabled,
    required String token,
  }) async {
    try {
      await ApiService.updateNotificationPreferences(
        notificationsEnabled: notificationsEnabled,
        propertyAlertsEnabled: propertyAlertsEnabled,
        messageAlertsEnabled: messageAlertsEnabled,
        newsletterEnabled: newsletterEnabled,
        token: token,
      );

      debugPrint('✅ Notification preferences updated');
    } catch (e) {
      debugPrint('Error updating notification preferences: $e');
    }
  }

  // Unsubscribe from topic (optional)
  static Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      debugPrint('✅ Unsubscribed from topic: $topic');
    } catch (e) {
      debugPrint('Error unsubscribing from topic: $e');
    }
  }

  // Subscribe to topic (for broadcast notifications)
  static Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      debugPrint('✅ Subscribed to topic: $topic');
    } catch (e) {
      debugPrint('Error subscribing to topic: $e');
    }
  }
}
