import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/main.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/auth/login_screen.dart';
import 'package:unhaspace/screens/splash/splash_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/course_service.dart';
import 'package:unhaspace/services/post_service.dart';
import 'package:unhaspace/services/user_service.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockUserService extends Mock implements UserService {}

class _MockPostService extends Mock implements PostService {}

class _MockCourseService extends Mock implements CourseService {}

void main() {
  testWidgets('UnhaspaceApp smoke test navigates from Splash to Login',
      (tester) async {
    final mockAuth = _MockAuthService();
    final mockUser = _MockUserService();
    final mockPost = _MockPostService();
    final mockCourse = _MockCourseService();

    when(() => mockAuth.currentUser).thenReturn(null);
    when(() => mockAuth.authStateChanges)
        .thenAnswer((_) => const Stream<User?>.empty());
    when(() => mockPost.streamPosts())
        .thenAnswer((_) => Stream<List<PostModel>>.value(const <PostModel>[]));
    when(() => mockCourse.streamCourses()).thenAnswer(
      (_) => Stream<List<CourseModel>>.value(const <CourseModel>[]),
    );

    final authProvider = AuthProvider(
      authService: mockAuth,
      userService: mockUser,
      fcmTokenFetcher: () async => null,
    );
    final postProvider = PostProvider(postService: mockPost);
    final courseProvider = CourseProvider(courseService: mockCourse);

    await tester.pumpWidget(
      UnhaspaceApp(
        authProvider: authProvider,
        postProvider: postProvider,
        courseProvider: courseProvider,
        home: const SplashScreen(splashDelay: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
