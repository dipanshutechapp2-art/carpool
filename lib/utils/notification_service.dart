// import 'dart:convert';
// import 'dart:developer';

// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Future<void> firebaseMessageBackgroundHandle(RemoteMessage message) async {
//   print("BackGround Message :: ${message.messageId}");
// }

// class NotificationService {
//   FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

//   initInfo() async {
//     await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
//       alert: true,
//       badge: true,
//       sound: true,
//     );
//     var request = await FirebaseMessaging.instance.requestPermission(
//       alert: true,
//       announcement: false,
//       badge: true,
//       carPlay: false,
//       criticalAlert: false,
//       provisional: false,
//       sound: true,
//     );

//     if (request.authorizationStatus == AuthorizationStatus.authorized || request.authorizationStatus == AuthorizationStatus.provisional) {
//       const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
//       var iosInitializationSettings = const DarwinInitializationSettings();
//       final InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid, iOS: iosInitializationSettings);
//       await flutterLocalNotificationsPlugin.initialize(initializationSettings, onDidReceiveNotificationResponse: (payload) {});
//       setupInteractedMessage();
//     }
//   }

//   Future<void> setupInteractedMessage() async {
//     RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
//     if (initialMessage != null) {
//       FirebaseMessaging.onBackgroundMessage((message) => firebaseMessageBackgroundHandle(message));
//     }

//     FirebaseMessaging.onMessage.listen((RemoteMessage message) {
//       print("::::::::::::onMessage:::::::::::::::::");
//       if (message.notification != null) {
//         print(message.notification.toString());
//         display(message);
//       }
//     });
//     FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
//       print("::::::::::::onMessageOpenedApp:::::::::::::::::");
//       if (message.notification != null) {
//         print(message.notification.toString());
//       }
//     });
//     print("::::::::::::Permission authorized:::::::::::::::::");
//     await FirebaseMessaging.instance.subscribeToTopic("QuicklAI");
//   }

//   static getToken() async {
//     String? token = await FirebaseMessaging.instance.getToken();
//     return token!;
//   }

//   void display(RemoteMessage message) async {
//     print('Got a message whilst in the foreground!');
//     print('Message data: ${message.notification!.body.toString()}');
//     try {
//       AndroidNotificationChannel channel = const AndroidNotificationChannel(
//         '0',
//         'goRide-customer',
//         description: 'Show QuickLAI Notification',
//         importance: Importance.max,
//       );
//       AndroidNotificationDetails notificationDetails = AndroidNotificationDetails(channel.id, channel.name,
//           channelDescription: 'your channel Description', importance: Importance.high, priority: Priority.high, ticker: 'ticker');
//       const DarwinNotificationDetails darwinNotificationDetails = DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true);
//       NotificationDetails notificationDetailsBoth = NotificationDetails(android: notificationDetails, iOS: darwinNotificationDetails);
//       await FlutterLocalNotificationsPlugin().show(
//         0,
//         message.notification!.title,
//         message.notification!.body,
//         notificationDetailsBoth,
//         payload: jsonEncode(message.data),
//       );
//     } on Exception catch (e) {
//       print(e.toString());
//     }
//   }
// }

import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/chat/inbox_screen.dart';
import 'package:poolmate/app/dashboard_screen.dart';
// Import necessary packages
// For print
// For Platform
// For jsonEncode

Future<void> firebaseMessageBackgroundHandle(RemoteMessage message) async {
  print("BackGround Message :: ${message.messageId}");
}

class NotificationService {
  FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // ✨ NEW: Central navigation handler
  void _handleMessageNavigation(Map<String, dynamic> data) {
    print("Handling navigation for data: $data");
    final type = data['type'];
    print("Notification type: $type");

    if (type == 'driverTracking') {
      Get.toNamed('/driverTracking', arguments: data);
    } else if (type == 'chat') {
      Get.offAll(() => const DashBoardScreen(), arguments: {'tabIndex': 3});
    } else {
      // Default navigation
      Get.offAll(() => const DashBoardScreen(), arguments: {'tabIndex': 3});
    }
  }

  initInfo() async {
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    var request = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (request.authorizationStatus == AuthorizationStatus.authorized ||
        request.authorizationStatus == AuthorizationStatus.provisional) {
      const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
      var iosInitializationSettings = const DarwinInitializationSettings();
      final InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid, iOS: iosInitializationSettings);

      await flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse notificationResponse) {
          print("Notification clicked! (onDidReceiveNotificationResponse) Payload: ${notificationResponse.payload}");
          if (notificationResponse.payload != null && notificationResponse.payload!.isNotEmpty) {
            final data = jsonDecode(notificationResponse.payload!);
            _handleMessageNavigation(data); // ✨ CHANGED: Use the central handler
          }
        },
      );

      setupInteractedMessage();
    }
  }

  Future<void> setupInteractedMessage() async {
    // 1. Handle messages when the app is opened from a TERMINATED state
    RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      print("App opened from terminated state by notification: ${initialMessage.messageId}");
      // ✨ CHANGED: Add navigation logic for terminated state
      _handleMessageNavigation(initialMessage.data);
    }

    // 2. Handle messages when the app is in the FOREGROUND
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("::::::::::::onMessage (Foreground):::::::::::::::::");
      if (message.notification != null) {
        print("Foreground Notification: ${message.notification!.title} - ${message.notification!.body}");
        display(message);
      }
    });

    // 3. Handle messages when the app is in the BACKGROUND state
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("::::::::::::onMessageOpenedApp (Background Click):::::::::::::::::");
      // ✨ CHANGED: Add navigation logic for background state
      _handleMessageNavigation(message.data);
    });

    // Token logic remains the same
    String? token;
    if (Platform.isAndroid) {
      token = await FirebaseMessaging.instance.getToken();
    } else if (Platform.isIOS) {
      token = await FirebaseMessaging.instance.getAPNSToken();
    }

    if (token != null) {
      print("FCM Token/APNs Token: $token");
      await FirebaseMessaging.instance.subscribeToTopic("QuicklAI"); // Make sure topic name is correct
      print("Subscribed to topic: QuicklAI");
    } else {
      print("Token not available yet, retrying later...");
    }
  }

  void display(RemoteMessage message) async {
    print('Displaying foreground notification!');
    try {
      AndroidNotificationChannel channel = const AndroidNotificationChannel(
    'high_importance_channel', // must be unique
  'QuicklAI Notifications',
  description: 'Used for important ride/chat updates',
  importance: Importance.max,
  playSound: true,
      );

      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      AndroidNotificationDetails notificationDetails = AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
          ticker: 'ticker');

      const DarwinNotificationDetails darwinNotificationDetails =
          DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true);

      NotificationDetails notificationDetailsBoth =
          NotificationDetails(android: notificationDetails, iOS: darwinNotificationDetails);

      await FlutterLocalNotificationsPlugin().show(
        0,
        message.notification?.title,
        message.notification?.body,
        notificationDetailsBoth,
        payload: jsonEncode(message.data), // Pass the data payload
      );
    } on Exception catch (e) {
      print("Error displaying notification: ${e.toString()}");
    }
  }

  static Future<String> getToken() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    String? token;

    if (Platform.isAndroid) {
      token = await messaging.getToken();
    } else if (Platform.isIOS) {
      token = await messaging.getAPNSToken();
    }

    return token ?? '';
  }
}