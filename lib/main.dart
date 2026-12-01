import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'screens/splash/splash_screen.dart';

// Setelah menjalankan `flutterfire configure` (T1.3), aktifkan import berikut:
// import 'firebase_options.dart';
// Setelah Orang 2 menyelesaikan T2.6, aktifkan import NotificationService:
// import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Ganti dengan:
    // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    await Firebase.initializeApp();
    // Setelah T2.6 siap:
    // FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    // await NotificationService().init();
  } catch (e) {
    debugPrint(
      'Firebase belum dikonfigurasi (jalankan flutterfire configure pada T1.3): $e',
    );
  }

  runApp(const UnhaspaceApp());
}

/// Root widget aplikasi UNHASPACE dengan MultiProvider.
class UnhaspaceApp extends StatelessWidget {
  const UnhaspaceApp({
    super.key,
    this.authProvider,
    this.home,
  });

  final AuthProvider? authProvider;
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        // Pada Milestone 2, daftarkan juga CourseProvider, PostProvider,
        // BookmarkProvider, dan WeatherProvider di sini.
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
