import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'widgets/state_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const UnhaspaceApp());
}

/// Root widget UNHASPACE (fondasi Tahap 0).
/// Pada Tahap 1 akan dihubungkan dengan Firebase.initializeApp() dan MultiProvider.
class UnhaspaceApp extends StatelessWidget {
  const UnhaspaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UNHASPACE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _FoundationPlaceholderScreen(),
    );
  }
}

class _FoundationPlaceholderScreen extends StatelessWidget {
  const _FoundationPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('UNHASPACE'),
      ),
      body: const EmptyStateWidget(
        icon: Icons.school_rounded,
        title: 'Fondasi UNHASPACE Siap',
        subtitle:
            'Tahap 0 selesai. Lanjutkan konfigurasi Firebase (flutterfire configure) dan pengembangan Tahap 1.',
      ),
    );
  }
}
