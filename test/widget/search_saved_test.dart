import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/bookmark_model.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/models/user_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/providers/bookmark_provider.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/saved/saved_screen.dart';
import 'package:unhaspace/screens/search/search_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/bookmark_service.dart';
import 'package:unhaspace/services/course_service.dart';
import 'package:unhaspace/services/post_service.dart';
import 'package:unhaspace/services/user_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUserService extends Mock implements UserService {}

class MockPostService extends Mock implements PostService {}

class MockCourseService extends Mock implements CourseService {}

class MockBookmarkService extends Mock implements BookmarkService {}

class MockFirebaseUser extends Mock implements User {}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required PostProvider postProvider,
  required CourseProvider courseProvider,
  required BookmarkProvider bookmarkProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<PostProvider>.value(value: postProvider),
      ChangeNotifierProvider<CourseProvider>.value(value: courseProvider),
      ChangeNotifierProvider<BookmarkProvider>.value(value: bookmarkProvider),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  late MockAuthService mockAuthService;
  late MockUserService mockUserService;
  late MockPostService mockPostService;
  late MockCourseService mockCourseService;
  late MockBookmarkService mockBookmarkService;

  final user = UserModel(
    uid: 'uid-1',
    name: 'Andi Mahasiswa',
    email: 'andi@student.unhas.ac.id',
    nim: 'D121221001',
    programStudy: 'Teknik Informatika',
    role: UserRole.mahasiswa,
    createdAt: DateTime(2026, 12, 1),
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
      title: 'Pengumuman Kelas Mobile',
      description: 'Pindah ke ruang PB-201.',
      category: PostCategory.classroom,
      courseId: 'mk-mobile',
      authorId: 'uid-1',
      authorName: 'Andi Mahasiswa',
      createdAt: DateTime(2026, 12, 1, 10, 0),
      updatedAt: DateTime(2026, 12, 1, 10, 0),
    ),
    PostModel(
      postId: 'p2',
      title: 'Tugas Normalisasi Basis Data',
      description: 'Kumpulkan minggu depan.',
      category: PostCategory.assignment,
      courseId: 'mk-basdat',
      authorId: 'uid-2',
      authorName: 'Budi',
      createdAt: DateTime(2026, 12, 1, 9, 0),
      updatedAt: DateTime(2026, 12, 1, 9, 0),
    ),
  ];

  setUp(() {
    mockAuthService = MockAuthService();
    mockUserService = MockUserService();
    mockPostService = MockPostService();
    mockCourseService = MockCourseService();
    mockBookmarkService = MockBookmarkService();

    when(() => mockPostService.streamPosts())
        .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));
    when(() => mockCourseService.streamCourses())
        .thenAnswer((_) => Stream<List<CourseModel>>.value(sampleCourses));
  });

  Future<AuthProvider> buildSignedInAuth() async {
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

  group('SearchScreen Widget Tests', () {
    testWidgets('menyaring publikasi berdasarkan kata kunci judul dan clear',
        (tester) async {
      when(() => mockBookmarkService.streamUserBookmarks(user.uid)).thenAnswer(
        (_) => Stream<List<BookmarkModel>>.value(const <BookmarkModel>[]),
      );

      final authProvider = await buildSignedInAuth();
      final postProvider = PostProvider(postService: mockPostService);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final bookmarkProvider =
          BookmarkProvider(bookmarkService: mockBookmarkService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          courseProvider: courseProvider,
          bookmarkProvider: bookmarkProvider,
          child: const SearchScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman Kelas Mobile'), findsOneWidget);
      expect(find.text('Tugas Normalisasi Basis Data'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('search_query_field')),
        'Basis Data',
      );
      await tester.pumpAndSettle();

      expect(find.text('Tugas Normalisasi Basis Data'), findsOneWidget);
      expect(find.text('Pengumuman Kelas Mobile'), findsNothing);

      await tester.tap(find.byKey(const Key('search_clear_button')));
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman Kelas Mobile'), findsOneWidget);
      expect(find.text('Tugas Normalisasi Basis Data'), findsOneWidget);
    });
  });

  group('SavedScreen Widget Tests', () {
    testWidgets('menampilkan empty state jika belum ada bookmark',
        (tester) async {
      when(() => mockBookmarkService.streamUserBookmarks(user.uid)).thenAnswer(
        (_) => Stream<List<BookmarkModel>>.value(const <BookmarkModel>[]),
      );

      final authProvider = await buildSignedInAuth();
      final postProvider = PostProvider(postService: mockPostService);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final bookmarkProvider =
          BookmarkProvider(bookmarkService: mockBookmarkService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          courseProvider: courseProvider,
          bookmarkProvider: bookmarkProvider,
          child: const SavedScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Informasi Tersimpan'), findsOneWidget);
    });

    testWidgets(
        'menampilkan daftar bookmark aktif dan kartu fallback jika post sudah dihapus',
        (tester) async {
      when(() => mockBookmarkService.streamUserBookmarks(user.uid)).thenAnswer(
        (_) => Stream<List<BookmarkModel>>.value([
          BookmarkModel(
            bookmarkId: 'uid-1_p1',
            userId: 'uid-1',
            postId: 'p1',
            savedAt: DateTime(2026, 12, 1, 11, 0),
          ),
          BookmarkModel(
            bookmarkId: 'uid-1_p-deleted',
            userId: 'uid-1',
            postId: 'p-deleted',
            savedAt: DateTime(2026, 12, 1, 10, 0),
          ),
        ]),
      );

      final authProvider = await buildSignedInAuth();
      final postProvider = PostProvider(postService: mockPostService);
      final courseProvider = CourseProvider(courseService: mockCourseService);
      final bookmarkProvider =
          BookmarkProvider(bookmarkService: mockBookmarkService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          courseProvider: courseProvider,
          bookmarkProvider: bookmarkProvider,
          child: const SavedScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman Kelas Mobile'), findsOneWidget);
      expect(find.text('Publikasi sudah dihapus'), findsOneWidget);
      expect(
        find.byKey(const Key('deleted_bookmark_p-deleted')),
        findsOneWidget,
      );
    });
  });
}
