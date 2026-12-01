import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/user_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/screens/profile/profile_settings_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/notification_service.dart';
import 'package:unhaspace/services/user_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUserService extends Mock implements UserService {}

class MockFirebaseUser extends Mock implements User {}

void main() {
  testWidgets('ProfileSettingsScreen toggle notifikasi memanggil NotificationService',
      (tester) async {
    final mockAuth = MockAuthService();
    final mockUser = MockUserService();
    final mockFirebaseUser = MockFirebaseUser();

    final user = UserModel(
      uid: 'uid-1',
      name: 'Andi Mahasiswa',
      email: 'andi@student.unhas.ac.id',
      nim: 'D121221001',
      programStudy: 'Teknik Informatika',
      role: UserRole.mahasiswa,
      createdAt: DateTime(2026, 12, 1),
    );

    when(() => mockFirebaseUser.uid).thenReturn(user.uid);
    when(() => mockAuth.currentUser).thenReturn(mockFirebaseUser);
    when(() => mockUser.getUserById(user.uid)).thenAnswer((_) async => user);

    final authProvider = AuthProvider(
      authService: mockAuth,
      userService: mockUser,
      fcmTokenFetcher: () async => null,
    );
    await authProvider.checkAuthStatus();

    final subscribed = <String>[];
    final unsubscribed = <String>[];

    final notificationService = NotificationService.testable(
      onSubscribeTopic: (topic) async => subscribed.add(topic),
      onUnsubscribeTopic: (topic) async => unsubscribed.add(topic),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: ProfileSettingsScreen(
            notificationService: notificationService,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final toggleFinder = find.byKey(const Key('notification_toggle_switch'));
    expect(toggleFinder, findsOneWidget);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    expect(notificationService.notificationsEnabled, isFalse);
    expect(unsubscribed, [FirestoreConstants.fcmTopicAllStudents]);

    await tester.tap(toggleFinder);
    await tester.pumpAndSettle();

    expect(notificationService.notificationsEnabled, isTrue);
    expect(subscribed, [FirestoreConstants.fcmTopicAllStudents]);
  });
}
