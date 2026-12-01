import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/course_provider.dart';
import 'providers/post_provider.dart';
import 'screens/splash/splash_screen.dart';

// Setelah Orang 2 menyelesaikan T2.6, aktifkan import NotificationService:
// import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Setelah T2.6 siap:
    // FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    // await NotificationService().init();
  } catch (e) {
    debugPrint('Gagal inisialisasi Firebase: $e');
  }

  runApp(const UnhaspaceApp());
}

/// Root widget aplikasi UNHASPACE dengan MultiProvider.
class UnhaspaceApp extends StatelessWidget {
  const UnhaspaceApp({
    super.key,
    this.authProvider,
    this.postProvider,
    this.courseProvider,
    this.home,
  });

  final AuthProvider? authProvider;
  final PostProvider? postProvider;
  final CourseProvider? courseProvider;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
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
        // Pada Milestone 2, daftarkan juga BookmarkProvider dan HolidayProvider di sini.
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
