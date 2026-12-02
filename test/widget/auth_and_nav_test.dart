import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/bookmark_model.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/models/holiday_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/models/user_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/providers/bookmark_provider.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/providers/holiday_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/auth/login_screen.dart';
import 'package:unhaspace/screens/auth/register_screen.dart';
import 'package:unhaspace/screens/courses/courses_screen.dart';
import 'package:unhaspace/screens/home/home_screen.dart';
import 'package:unhaspace/screens/main_navigation_screen.dart';
import 'package:unhaspace/screens/saved/saved_screen.dart';
import 'package:unhaspace/screens/search/search_screen.dart';
import 'package:unhaspace/screens/splash/splash_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/bookmark_service.dart';
import 'package:unhaspace/services/course_service.dart';
import 'package:unhaspace/services/holiday_api_service.dart';
import 'package:unhaspace/services/post_service.dart';
import 'package:unhaspace/services/user_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUserService extends Mock implements UserService {}

class MockPostService extends Mock implements PostService {}

class MockCourseService extends Mock implements CourseService {}

class MockBookmarkService extends Mock implements BookmarkService {}

class MockHolidayApiService extends Mock implements HolidayApiService {}

class MockUserCredential extends Mock implements UserCredential {}

class MockFirebaseUser extends Mock implements User {}

Widget _buildTestApp({
  required AuthProvider authProvider,
  PostProvider? postProvider,
  CourseProvider? courseProvider,
  BookmarkProvider? bookmarkProvider,
  HolidayProvider? holidayProvider,
  required Widget home,
}) {
  final mockPostService = MockPostService();
  when(() => mockPostService.streamPosts())
      .thenAnswer((_) => Stream<List<PostModel>>.value(const <PostModel>[]));
  final resolvedPostProvider =
      postProvider ?? PostProvider(postService: mockPostService);

  final mockCourseService = MockCourseService();
  when(() => mockCourseService.streamCourses()).thenAnswer(
    (_) => Stream<List<CourseModel>>.value(const <CourseModel>[]),
  );
  final resolvedCourseProvider =
      courseProvider ?? CourseProvider(courseService: mockCourseService);

  final mockBookmarkService = MockBookmarkService();
  when(() => mockBookmarkService.streamUserBookmarks(any())).thenAnswer(
    (_) => Stream<List<BookmarkModel>>.value(const <BookmarkModel>[]),
  );
  final resolvedBookmarkProvider =
      bookmarkProvider ?? BookmarkProvider(bookmarkService: mockBookmarkService);

  final mockHolidayApiService = MockHolidayApiService();
  when(() => mockHolidayApiService.fetchUpcomingHolidays()).thenAnswer(
    (_) async => <HolidayModel>[
      HolidayModel(
        date: DateTime(2026, 12, 25),
        localName: 'Hari Raya Natal',
        name: 'Christmas Day',
        countryCode: 'ID',
        types: const ['Public'],
      ),
    ],
  );
  final resolvedHolidayProvider =
      holidayProvider ?? HolidayProvider(apiService: mockHolidayApiService);

  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<PostProvider>.value(value: resolvedPostProvider),
      ChangeNotifierProvider<CourseProvider>.value(
        value: resolvedCourseProvider,
      ),
      ChangeNotifierProvider<BookmarkProvider>.value(
        value: resolvedBookmarkProvider,
      ),
      ChangeNotifierProvider<HolidayProvider>.value(
        value: resolvedHolidayProvider,
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: home,
    ),
  );
}

void main() {
  late MockAuthService mockAuthService;
  late MockUserService mockUserService;

  final mahasiswaUser = UserModel(
    uid: 'uid-mhs-1',
    name: 'Andi Mahasiswa',
    email: 'andi@student.unhas.ac.id',
    nim: 'D121221001',
    programStudy: 'Teknik Informatika',
    role: UserRole.mahasiswa,
    createdAt: DateTime(2026, 12, 1),
  );

  final adminUser = mahasiswaUser.copyWith(
    uid: 'uid-admin-1',
    name: 'Admin Unhaspace',
    role: UserRole.admin,
  );

  setUp(() {
    mockAuthService = MockAuthService();
    mockUserService = MockUserService();
  });

  group('LoginScreen & RegisterScreen Widget Tests', () {
    testWidgets('LoginScreen menampilkan error validasi saat submit kosong',
        (tester) async {
      final authProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: authProvider,
          home: const LoginScreen(),
        ),
      );

      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
    });

    testWidgets('LoginScreen berhasil login dan berpindah ke MainNavigationScreen',
        (tester) async {
      final mockCredential = MockUserCredential();
      final mockFirebaseUser = MockFirebaseUser();

      when(() => mockFirebaseUser.uid).thenReturn(mahasiswaUser.uid);
      when(() => mockCredential.user).thenReturn(mockFirebaseUser);
      when(
        () => mockAuthService.loginWithEmail(
          email: mahasiswaUser.email,
          password: 'password123',
        ),
      ).thenAnswer((_) async => mockCredential);
      when(() => mockUserService.getUserById(mahasiswaUser.uid))
          .thenAnswer((_) async => mahasiswaUser);
      when(() => mockUserService.updateFcmToken(any(), any()))
          .thenAnswer((_) async {});

      final authProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => 'fcm-test-token',
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: authProvider,
          home: const LoginScreen(),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('login_email_field')),
        mahasiswaUser.email,
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'password123',
      );
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationScreen), findsOneWidget);
      expect(authProvider.isAuthenticated, isTrue);
    });

    testWidgets('RegisterScreen menampilkan seluruh field dan validasi input kosong',
        (tester) async {
      final authProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: authProvider,
          home: const RegisterScreen(),
        ),
      );

      expect(find.byKey(const Key('register_name_field')), findsOneWidget);
      expect(find.byKey(const Key('register_nim_field')), findsOneWidget);
      expect(find.byKey(const Key('register_prodi_field')), findsOneWidget);
      expect(find.byKey(const Key('register_email_field')), findsOneWidget);
      expect(find.byKey(const Key('register_password_field')), findsOneWidget);
      expect(
        find.byKey(const Key('register_confirm_password_field')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('register_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('NIM wajib diisi.'), findsOneWidget);
      expect(find.text('Program studi wajib diisi.'), findsOneWidget);
      expect(find.text('Email wajib diisi.'), findsOneWidget);
    });
  });

  group('MainNavigationScreen & RBAC ProfileScreen Widget Tests', () {
    testWidgets('Floating Pill Dock berpindah antar menu utama dan Search Bar membuka SearchScreen',
        (tester) async {
      when(() => mockAuthService.currentUser).thenReturn(null);

      final authProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: authProvider,
          home: const MainNavigationScreen(),
        ),
      );

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('UNHASPACE'), findsOneWidget);

      await tester.tap(find.text('Mata Kuliah'));
      await tester.pumpAndSettle();
      expect(find.byType(CoursesScreen), findsOneWidget);
      expect(find.text('Mata Kuliah'), findsWidgets);

      await tester.tap(find.text('Tersimpan'));
      await tester.pumpAndSettle();
      expect(find.byType(SavedScreen), findsOneWidget);

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('Belum Masuk Akun'), findsOneWidget);

      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home_search_bar')));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
    });

    testWidgets('ProfileScreen menyembunyikan menu Admin untuk mahasiswa dan menampilkannya untuk admin',
        (tester) async {
      final mockFirebaseUser = MockFirebaseUser();

      // 1. Akun Mahasiswa
      when(() => mockFirebaseUser.uid).thenReturn(mahasiswaUser.uid);
      when(() => mockAuthService.currentUser).thenReturn(mockFirebaseUser);
      when(() => mockUserService.getUserById(mahasiswaUser.uid))
          .thenAnswer((_) async => mahasiswaUser);

      final mhsProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );
      await mhsProvider.checkAuthStatus();

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: mhsProvider,
          home: const MainNavigationScreen(initialIndex: 4),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(mahasiswaUser.name), findsOneWidget);
      expect(
        find.byKey(const Key('admin_manage_courses_tile')),
        findsNothing,
      );

      // 2. Akun Admin
      when(() => mockFirebaseUser.uid).thenReturn(adminUser.uid);
      when(() => mockUserService.getUserById(adminUser.uid))
          .thenAnswer((_) async => adminUser);

      final adminProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );
      await adminProvider.checkAuthStatus();

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: adminProvider,
          home: const MainNavigationScreen(initialIndex: 4),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(adminUser.name), findsOneWidget);
      expect(
        find.byKey(const Key('admin_manage_courses_tile')),
        findsOneWidget,
      );
    });

    testWidgets('SplashScreen mengarahkan ke LoginScreen jika belum login',
        (tester) async {
      when(() => mockAuthService.currentUser).thenReturn(null);

      final authProvider = AuthProvider(
        authService: mockAuthService,
        userService: mockUserService,
        fcmTokenFetcher: () async => null,
      );

      await tester.pumpWidget(
        _buildTestApp(
          authProvider: authProvider,
          home: const SplashScreen(splashDelay: Duration.zero),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
