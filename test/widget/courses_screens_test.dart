import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/models/user_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/admin/manage_courses_screen.dart';
import 'package:unhaspace/screens/courses/courses_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/course_service.dart';
import 'package:unhaspace/services/post_service.dart';
import 'package:unhaspace/services/user_service.dart';

class MockCourseService extends Mock implements CourseService {}

class MockPostService extends Mock implements PostService {}

class MockAuthService extends Mock implements AuthService {}

class MockUserService extends Mock implements UserService {}

class MockFirebaseUser extends Mock implements User {}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required CourseProvider courseProvider,
  required PostProvider postProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<CourseProvider>.value(value: courseProvider),
      ChangeNotifierProvider<PostProvider>.value(value: postProvider),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  late MockCourseService mockCourseService;
  late MockPostService mockPostService;
  late MockAuthService mockAuthService;
  late MockUserService mockUserService;

  final mahasiswaUser = UserModel(
    uid: 'uid-mhs',
    name: 'Andi Mahasiswa',
    email: 'andi@student.unhas.ac.id',
    nim: 'D121221001',
    programStudy: 'Teknik Informatika',
    role: UserRole.mahasiswa,
    createdAt: DateTime(2026, 12, 1),
  );

  final adminUser = mahasiswaUser.copyWith(
    uid: 'uid-admin',
    name: 'Admin Unhaspace',
    role: UserRole.admin,
  );

  const sampleCourses = [
    CourseModel(
      courseId: 'mk-mobile',
      courseCode: 'IF3201',
      courseName: 'Pemrograman Mobile',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-basdat',
      courseCode: 'IF2203',
      courseName: 'Basis Data',
      programStudy: 'Teknik Informatika',
    ),
  ];

  final samplePosts = [
    PostModel(
      postId: 'p1',
      title: 'Info Kelas Pemrograman Mobile',
      description: 'Pertemuan minggu ini dilaksanakan di ruang PB-201.',
      category: PostCategory.classroom,
      courseId: 'mk-mobile',
      authorId: 'uid-mhs',
      authorName: 'Andi Mahasiswa',
      createdAt: DateTime(2026, 12, 1, 10, 0),
      updatedAt: DateTime(2026, 12, 1, 10, 0),
    ),
    PostModel(
      postId: 'p2',
      title: 'Tugas Normalisasi Basis Data',
      description: 'Kerjakan soal nomor 1 sampai 5.',
      category: PostCategory.assignment,
      courseId: 'mk-basdat',
      authorId: 'uid-mhs',
      authorName: 'Andi Mahasiswa',
      createdAt: DateTime(2026, 12, 1, 9, 0),
      updatedAt: DateTime(2026, 12, 1, 9, 0),
    ),
  ];

  setUp(() {
    mockCourseService = MockCourseService();
    mockPostService = MockPostService();
    mockAuthService = MockAuthService();
    mockUserService = MockUserService();

    when(() => mockCourseService.streamCourses())
        .thenAnswer((_) => Stream<List<CourseModel>>.value(sampleCourses));
    when(() => mockPostService.streamPosts())
        .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));
  });

  Future<AuthProvider> buildSignedInAuth(UserModel user) async {
    final mockFirebaseUser = MockFirebaseUser();
    when(() => mockFirebaseUser.uid).thenReturn(user.uid);
    when(() => mockAuthService.currentUser).thenReturn(mockFirebaseUser);
    when(() => mockUserService.getUserById(user.uid))
        .thenAnswer((_) async => user);

    final provider = AuthProvider(
      authService: mockAuthService,
      userService: mockUserService,
      fcmTokenFetcher: () async => null,
    );
    await provider.checkAuthStatus();
    return provider;
  }

  group('CoursesScreen Widget Tests', () {
    testWidgets(
        'mahasiswa melihat daftar mata kuliah, tombol admin tersembunyi, dan tap membuka CoursePostsScreen',
        (tester) async {
      final authProvider = await buildSignedInAuth(mahasiswaUser);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const CoursesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pemrograman Mobile'), findsOneWidget);
      expect(find.text('Basis Data'), findsOneWidget);
      expect(
        find.byKey(const Key('courses_manage_admin_button')),
        findsNothing,
      );

      // Tap mata kuliah Pemrograman Mobile -> hanya post mk-mobile yang tampil
      await tester.tap(find.text('Pemrograman Mobile'));
      await tester.pumpAndSettle();

      expect(find.byType(CoursePostsScreen), findsOneWidget);
      expect(find.text('Info Kelas Pemrograman Mobile'), findsOneWidget);
      expect(find.text('Tugas Normalisasi Basis Data'), findsNothing);
      // Mahasiswa belum mengikuti mk-mobile -> FAB disembunyikan & notice tampil
      expect(
        find.byKey(const Key('course_create_post_fab')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('course_posts_enroll_notice')),
        findsOneWidget,
      );
    });

    testWidgets(
        'mahasiswa yang mengikuti mata kuliah melihat FAB buat informasi di CoursePostsScreen',
        (tester) async {
      final enrolledMahasiswa = mahasiswaUser.copyWith(
        enrolledCourseIds: const ['mk-mobile'],
      );
      final authProvider = await buildSignedInAuth(enrolledMahasiswa);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const CoursePostsScreen(
            course: CourseModel(
              courseId: 'mk-mobile',
              courseCode: 'IF3201',
              courseName: 'Pemrograman Mobile',
              programStudy: 'Teknik Informatika',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('course_create_post_fab')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('course_posts_enroll_notice')),
        findsNothing,
      );
    });

    testWidgets('admin melihat tombol Kelola Mata Kuliah di AppBar CoursesScreen',
        (tester) async {
      final authProvider = await buildSignedInAuth(adminUser);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const CoursesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('courses_manage_admin_button')),
        findsOneWidget,
      );
    });

    testWidgets(
        'menampilkan Mata Kuliah Saya saat enrolled dan tombol Ikuti memanggil updateEnrolledCourses',
        (tester) async {
      when(() => mockUserService.updateEnrolledCourses(any(), any()))
          .thenAnswer((_) async {});

      final authProvider = await buildSignedInAuth(mahasiswaUser);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const CoursesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('enroll_course_mk-mobile')));
      await tester.pumpAndSettle();

      verify(
        () => mockUserService.updateEnrolledCourses(
          mahasiswaUser.uid,
          ['mk-mobile'],
        ),
      ).called(1);
      expect(find.text('Mata Kuliah Saya (1)'), findsOneWidget);
      expect(find.text('Diikuti'), findsNWidgets(2));
    });
  });

  group('ManageCoursesScreen RBAC Widget Tests', () {
    testWidgets('mahasiswa ditolak masuk ke ManageCoursesScreen',
        (tester) async {
      final authProvider = await buildSignedInAuth(mahasiswaUser);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const ManageCoursesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akses Terbatas'), findsOneWidget);
      expect(find.byKey(const Key('add_course_fab')), findsNothing);
    });

    testWidgets(
        'admin melihat daftar mata kuliah, tombol seed, dan dialog tambah mata kuliah',
        (tester) async {
      final authProvider = await buildSignedInAuth(adminUser);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          courseProvider: courseProvider,
          postProvider: postProvider,
          child: const ManageCoursesScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('seed_courses_button')), findsOneWidget);
      expect(find.text('IF3201 - Pemrograman Mobile'), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_course_fab')));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Mata Kuliah'), findsOneWidget);
      expect(find.byKey(const Key('course_code_field')), findsOneWidget);
      expect(find.byKey(const Key('course_name_field')), findsOneWidget);
      expect(find.byKey(const Key('course_prodi_field')), findsOneWidget);
    });
  });
}
