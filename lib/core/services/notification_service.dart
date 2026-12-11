import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chattyapp/core/routing/routes.dart';
import 'package:flutter/material.dart';

import 'app_logging_service.dart';

// Top-level function for background handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogging.logInfo('Handling background message: ${message.messageId}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  // Global navigator key for navigation
  static GlobalKey<NavigatorState>? navigatorKey;

  Future<void> initialize() async {
    // Request permissions
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      AppLogging.logError('User granted permission');
    } else {
      AppLogging.logError('User declined or has not accepted permission');
      return;
    }

    // Get FCM token
    final token = await _messaging.getToken();
    if (token != null) {
      await _saveTokenToFirestore(token);
      AppLogging.logInfo('FCM Token: $token');
    }

    // Listen to token refresh
    _messaging.onTokenRefresh.listen(_saveTokenToFirestore);

    // Initialize local notifications
    await _initializeLocalNotifications();

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle background messages
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Handle notification taps when app is in background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Check if app was opened from a notification
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    // Create notification channel for Android
    const androidChannel = AndroidNotificationChannel(
      'chat_messages',
      'Chat Messages',
      description: 'Notifications for new messages',
      importance: Importance.high,
      playSound: true,
    );

    await _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(androidChannel);
  }

  void _handleForegroundMessage(RemoteMessage message) {
    AppLogging.logInfo('Foreground message: ${message.notification?.title}');
    _showLocalNotification(message);
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    const androidDetails = AndroidNotificationDetails(
      'chat_messages',
      'Chat Messages',
      channelDescription: 'Notifications for new messages',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      message.hashCode,
      message.notification?.title ?? 'New Message',
      message.notification?.body ?? '',
      details,
      payload: jsonEncode(message.data),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    AppLogging.logInfo('Notification tapped: ${message.data}');
    _navigateToChat(message.data);
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      final data = jsonDecode(response.payload!);
      _navigateToChat(data);
    }
  }

  void _navigateToChat(Map<String, dynamic> data) {
    if (navigatorKey?.currentState != null) {
      navigatorKey!.currentState!.pushNamed(
        Routes.chatScreen,
        arguments: {
          'receiverId': data['senderId'] ?? '',
          'receiverName': data['senderName'] ?? 'User',
          'receiverProfilePic': data['senderProfilePic'] ?? '',
        },
      );
    }
  }

  Future<void> _saveTokenToFirestore(String token) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      try {
        await FirebaseFirestore.instance.collection('users').doc(userId).update({'fcmToken': token});
        AppLogging.logInfo('FCM token saved to Firestore');
      } catch (e) {
        AppLogging.logError('Error saving FCM token: $e');
      }
    }
  }

  Future<void> deleteToken() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      await _messaging.deleteToken();
      await FirebaseFirestore.instance.collection('users').doc(userId).update({'fcmToken': FieldValue.delete()});
    }
  }

  // Send notification to specific user
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();

      final fcmToken = userDoc.data()?['fcmToken'] as String?;

      if (fcmToken != null) {
        // This would typically be done via Cloud Functions
        // For now, we'll just log it
        AppLogging.logInfo('Would send notification to token: $fcmToken');
      }
    } catch (e) {
      AppLogging.logError('Error sending notification: $e');
    }
  }
}
