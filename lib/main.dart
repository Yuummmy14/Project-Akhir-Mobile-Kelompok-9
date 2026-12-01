import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/bookmark_provider.dart';
import 'providers/course_provider.dart';
import 'providers/holiday_provider.dart';
import 'providers/post_provider.dart';
import 'screens/splash/splash_screen.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Gagal inisialisasi Firebase / Notifikasi: $e');
  }

  runApp(const UnhaspaceApp());
}

/// Root widget aplikasi UNHASPACE dengan ke-5 Provider resmi PRD v2.0
/// serta integrasi `NotificationService` ke `BookmarkProvider`.
class UnhaspaceApp extends StatelessWidget {
  const UnhaspaceApp({
    super.key,
    this.authProvider,
    this.postProvider,
    this.courseProvider,
    this.bookmarkProvider,
    this.holidayProvider,
    this.notificationService,
    this.home,
  });

  final AuthProvider? authProvider;
  final PostProvider? postProvider;
  final CourseProvider? courseProvider;
  final BookmarkProvider? bookmarkProvider;
  final HolidayProvider? holidayProvider;
  final NotificationService? notificationService;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    final resolvedNotificationService =
        notificationService ?? NotificationService.instance;

    return MultiProvider(
      providers: [
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        if (postProvider != null)
          ChangeNotifierProvider<PostProvider>.value(value: postProvider!)
        else
          ChangeNotifierProvider<PostProvider>(create: (_) => PostProvider()),
        if (courseProvider != null)
          ChangeNotifierProvider<CourseProvider>.value(value: courseProvider!)
        else
          ChangeNotifierProvider<CourseProvider>(
            create: (_) => CourseProvider(),
          ),
        if (bookmarkProvider != null)
          ChangeNotifierProvider<BookmarkProvider>.value(
            value: bookmarkProvider!,
          )
        else
          ChangeNotifierProvider<BookmarkProvider>(
            create: (_) => BookmarkProvider(
              onScheduleReminder:
                  resolvedNotificationService.scheduleDeadlineReminder,
              onCancelReminder: resolvedNotificationService.cancelReminder,
            ),
          ),
        if (holidayProvider != null)
          ChangeNotifierProvider<HolidayProvider>.value(
            value: holidayProvider!,
          )
        else
          ChangeNotifierProvider<HolidayProvider>(
            create: (_) => HolidayProvider(),
          ),
      ],
      child: MaterialApp(
        title: 'UNHASPACE',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: home ?? const SplashScreen(),
      ),
    );
  }
}
