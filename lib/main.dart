import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';

// 🔥 IMPORTANT
import 'firebase_options.dart';

// 🧠 THEME
import 'theme_provider.dart';

import 'business/business_main_screen.dart';
import 'business/waiting_approval_screen.dart';
import 'auth/splash_screen.dart';
import 'auth/onboarding_screen.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import 'client/home_screen.dart';
import 'admin/admin_dashboard.dart';

/// 🔔 LOCAL NOTIFICATION INSTANCE
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// 🔔 BACKGROUND HANDLER
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print("🔔 Background message: ${message.notification?.title}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform);

  /// 🔥 FCM MOBILE ONLY
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler);

    try {
      await initNotifications();
    } catch (e) {
      print("❌ Notification error: $e");
    }
  }

  /// 🔥 THEME PROVIDER
 runApp(
  ChangeNotifierProvider(
    create: (_) => ThemeProvider()..loadTheme(),
    child: MyApp(),
  ),
);
}

/// 🔥 INIT NOTIFICATIONS
Future<void> initNotifications() async {
  if (kIsWeb) return;

  FirebaseMessaging messaging = FirebaseMessaging.instance;

  NotificationSettings settings = await messaging.requestPermission();
  print("🔐 Permission: ${settings.authorizationStatus}");

  String? token = await messaging.getToken();
  print("🔥 FCM TOKEN: $token");

  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings = InitializationSettings(
    android: androidSettings,
  );

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    print("📩 Foreground: ${message.notification?.title}");

    if (message.notification != null) {
      await flutterLocalNotificationsPlugin.show(
        0,
        message.notification!.title,
        message.notification!.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'channel_id',
            'channel_name',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  });

  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    print("📲 Notification clicked!");
  });
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {

    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'Investra',
      debugShowCheckedModeBanner: false,

      /// 🌗 THEME SWITCH
      themeMode: themeProvider.currentMode,

      /// 🌞 LIGHT MODE
      theme: ThemeData(
        fontFamily: 'Poppins',
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFFAFAFA),
        primaryColor: const Color(0xFFFF6B6B), // Vibrant Coral
        colorScheme: const ColorScheme.light(
          primary: Color(0xFFFF6B6B),
          secondary: Color(0xFF4D96FF), // Sky Blue
          surface: Color(0xFFFFFFFF),
          error: Color(0xFFFF4D4D), // Red
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Color(0xFF2D3436), // Soft Charcoal
        ),
      ),

      /// 🌙 DARK MODE (Adapted for Fintech if toggled, else remains clean)
      darkTheme: ThemeData(
        fontFamily: 'Poppins',
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1E272E), // Dark Navy Background
        primaryColor: const Color(0xFFFF6B6B), // Vibrant Coral
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF6B6B),
          secondary: Color(0xFF4D96FF), // Sky Blue
          surface: Color(0xFF2C3E50), // Slate Blue
          error: Color(0xFFFF4D4D), // Red
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: Colors.white,
        ),
      ),

      home: SplashScreen(),

      routes: {
        "/onboarding": (context) => OnboardingScreen(),
        "/login": (context) => LoginScreen(),
        "/register": (context) => RegisterScreen(),
        "/home": (context) => HomeScreen(),
        "/business_dashboard": (context) {
          final uid = FirebaseAuth.instance.currentUser!.uid;
          return BusinessMainScreen(businessId: uid);
        },
        "/admin_dashboard": (context) {
          final uid = FirebaseAuth.instance.currentUser!.uid;
          return AdminDashboard(businessId: uid);
        },
        "/waiting_approval": (context) => const WaitingApprovalScreen(),
      },
    );
  }
}