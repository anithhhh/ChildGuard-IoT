
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static const String vapidKey =
      'BCGq5eQwsbxgPpEgSWQUwndd209Nqdhn3LYMb_iVmi5h-dGRzkIGQmZg3GtJCPNpX-hsbbkA4D_-b-cVxl6Ubzo';

  static Future<String?> enableNotifications() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // Request notification permission
      final permission = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (permission.authorizationStatus !=
              AuthorizationStatus.authorized &&
          permission.authorizationStatus !=
              AuthorizationStatus.provisional) {
        debugPrint('Notification permission denied');
        return null;
      }

      // Listen for the registration result.
      final registration = messaging.onRegistered.first;

      // Register ChildGuard for Firebase Messaging.
      await messaging.register(
        vapidKey: kIsWeb ? vapidKey : null,
        serviceWorkerScriptPath:
            kIsWeb ? '/firebase-messaging-sw.js' : null,
      );

      // Wait for Firebase to return the installation ID.
     await registration.timeout(
  const Duration(seconds: 20),
);

     debugPrint('ChildGuard registration completed');

// ignore: deprecated_member_use
final fcmToken = await messaging.getToken(
  vapidKey: kIsWeb ? vapidKey : null,
  serviceWorkerScriptPath:
      kIsWeb ? '/firebase-messaging-sw.js' : null,
);

if (fcmToken == null || fcmToken.isEmpty) {
  debugPrint('No FCM token returned');
  return null;
}

debugPrint('FCM token obtained successfully');

return fcmToken;
    } catch (e) {
      debugPrint('Push notification setup error: $e');
      return null;
    }
  }
}
