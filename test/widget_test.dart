import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/main.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/screens/auth/login_screen.dart';
import 'package:unhaspace/screens/splash/splash_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/user_service.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockUserService extends Mock implements UserService {}

void main() {
  testWidgets('UnhaspaceApp smoke test navigates from Splash to Login',
      (tester) async {
    final mockAuth = _MockAuthService();
    final mockUser = _MockUserService();
    when(() => mockAuth.currentUser).thenReturn(null);
    when(() => mockAuth.authStateChanges)
        .thenAnswer((_) => const Stream<User?>.empty());

    final authProvider = AuthProvider(
      authService: mockAuth,
      userService: mockUser,
      fcmTokenFetcher: () async => null,
    );

    await tester.pumpWidget(
      UnhaspaceApp(
        authProvider: authProvider,
        home: const SplashScreen(splashDelay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
