import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/models/user_model.dart';
import 'package:unhaspace/providers/auth_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/home/home_screen.dart';
import 'package:unhaspace/screens/post/create_post_screen.dart';
import 'package:unhaspace/screens/post/detail_post_screen.dart';
import 'package:unhaspace/services/auth_service.dart';
import 'package:unhaspace/services/post_service.dart';
import 'package:unhaspace/services/user_service.dart';
import 'package:unhaspace/widgets/category_filter_bar.dart';
import 'package:unhaspace/widgets/post_card.dart';

class MockPostService extends Mock implements PostService {}

class MockAuthService extends Mock implements AuthService {}

class MockUserService extends Mock implements UserService {}

class MockFirebaseUser extends Mock implements User {}

Widget _wrapWithProviders({
  required AuthProvider authProvider,
  required PostProvider postProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<PostProvider>.value(value: postProvider),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  late MockPostService mockPostService;
  late MockAuthService mockAuthService;
  late MockUserService mockUserService;

  final ownerUser = UserModel(
    uid: 'uid-owner',
    name: 'Andi Pemilik',
    email: 'andi@student.unhas.ac.id',
    nim: 'D121221001',
    programStudy: 'Teknik Informatika',
    role: UserRole.mahasiswa,
    enrolledCourseIds: const ['mk-mobile', 'mk-basdat'],
    createdAt: DateTime(2026, 12, 1),
  );

  final otherUser = ownerUser.copyWith(
    uid: 'uid-other',
    name: 'Mahasiswa Lain',
  );

  final adminUser = ownerUser.copyWith(
    uid: 'uid-admin',
    name: 'Admin Unhaspace',
    role: UserRole.admin,
  );

  final samplePosts = [
    PostModel(
      postId: 'post-1',
      title: 'Pengumuman Kuliah Pengganti',
      description: 'Kuliah pengganti dilaksanakan hari Jumat pukul 10:00 WITA.',
      category: PostCategory.announcement,
      courseId: 'mk-mobile',
      authorId: 'uid-owner',
      authorName: 'Andi Pemilik',
      createdAt: DateTime(2026, 12, 1, 10, 0),
      updatedAt: DateTime(2026, 12, 1, 10, 0),
    ),
    PostModel(
      postId: 'post-2',
      title: 'Tugas Basis Data Lanjut',
      description: 'Kerjakan normalisasi tabel hingga 3NF.',
      category: PostCategory.assignment,
      courseId: 'mk-basdat',
      authorId: 'uid-other',
      authorName: 'Mahasiswa Lain',
      deadline: DateTime(2026, 12, 10),
      createdAt: DateTime(2026, 12, 1, 9, 0),
      updatedAt: DateTime(2026, 12, 1, 9, 0),
    ),
  ];

  setUp(() {
    mockPostService = MockPostService();
    mockAuthService = MockAuthService();
    mockUserService = MockUserService();
  });

  Future<AuthProvider> buildSignedInAuthProvider(UserModel user) async {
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

  group('HomeScreen Widget Tests', () {
    testWidgets('menampilkan daftar post, filter kategori, dan FAB menuju CreatePostScreen',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_highlight_pageview')), findsOneWidget);
      expect(find.text('Pengumuman Kuliah Pengganti'), findsOneWidget);
      expect(find.text('Tugas Basis Data Lanjut'), findsWidgets);

      // Filter berdasarkan kategori Tugas
      await tester.tap(
        find.descendant(
          of: find.byType(CategoryFilterBar),
          matching: find.text('Tugas'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(PostCard),
          matching: find.text('Tugas Basis Data Lanjut'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PostCard),
          matching: find.text('Pengumuman Kuliah Pengganti'),
        ),
        findsNothing,
      );

      // Kembali ke Semua lalu tekan FAB untuk membuka CreatePostScreen
      await tester.tap(find.text('Semua'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_create_post_fab')));
      await tester.pumpAndSettle();

      expect(find.byType(CreatePostScreen), findsOneWidget);
    });

    testWidgets('menampilkan empty state ketika belum ada publikasi',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(const <PostModel>[]));

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const HomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Informasi'), findsOneWidget);
    });

    testWidgets(
        'menampilkan hanya post matkul yang diikuti saat enrolledCourseIds terisi dan semua saat tap Semua Info',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const HomeScreen(
            enrolledCourseIds: ['mk-mobile'],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default hanya tampil post dari mk-mobile
      expect(find.text('Pengumuman Kuliah Pengganti'), findsOneWidget);
      expect(find.text('Tugas Basis Data Lanjut'), findsNothing);

      // Tap Semua Info -> kedua post tampil
      await tester.tap(find.byKey(const Key('home_filter_all_posts')));
      await tester.pumpAndSettle();

      expect(find.text('Pengumuman Kuliah Pengganti'), findsOneWidget);
      expect(find.text('Tugas Basis Data Lanjut'), findsWidgets);
    });

    testWidgets(
        'HomeScreen menampilkan Smart Banner 3-slide dan tombol Kalender Akademik',
        (tester) async {
      final upcomingPost = PostModel(
        postId: 'p-upcoming',
        title: 'Submit Proyek Mobile',
        description: 'Kumpul via Sikola sebelum tengah malam',
        category: PostCategory.assignment,
        courseId: 'mk-mobile',
        authorId: 'uid-owner',
        authorName: 'Mahasiswa Owner',
        deadline: DateTime.now().add(const Duration(days: 2)),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      when(() => mockPostService.streamPosts()).thenAnswer(
        (_) => Stream<List<PostModel>>.value([upcomingPost, samplePosts.first]),
      );

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);
      var calendarOpened = false;

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: HomeScreen(
            onOpenCalendar: () => calendarOpened = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Slide 1 tampil: Deadline Terdekat
      expect(find.byKey(const Key('home_highlight_pageview')), findsOneWidget);
      expect(find.text('Deadline Terdekat'), findsOneWidget);
      expect(find.text('Submit Proyek Mobile'), findsWidgets);

      // Geser ke Slide 2: Pengumuman Terbaru
      await tester.drag(
        find.byKey(const Key('home_highlight_pageview')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pengumuman Terbaru'), findsOneWidget);

      // Geser ke Slide 3: Hari Libur
      await tester.drag(
        find.byKey(const Key('home_highlight_pageview')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('banner_slide_holiday')), findsOneWidget);

      // Tap tombol kalender di AppBar
      await tester.tap(find.byKey(const Key('home_calendar_icon_button')));
      await tester.pumpAndSettle();
      expect(calendarOpened, isTrue);
    });
  });

  group('CreatePostScreen Widget Tests', () {
    testWidgets('menampilkan validasi error saat form disubmit kosong',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(const <PostModel>[]));

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const CreatePostScreen(),
        ),
      );

      expect(find.byKey(const Key('create_post_title_field')), findsOneWidget);
      expect(
        find.byKey(const Key('create_post_category_dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('create_post_course_dropdown')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('create_post_description_field')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const Key('create_post_submit_button')),
      );
      await tester.tap(find.byKey(const Key('create_post_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Judul informasi wajib diisi.'), findsOneWidget);
      expect(find.text('Deskripsi informasi wajib diisi.'), findsOneWidget);
    });

    testWidgets(
        'mahasiswa tanpa mata kuliah diikuti melihat empty state dan tidak bisa submit',
        (tester) async {
      final unenrolledUser = ownerUser.copyWith(
        enrolledCourseIds: const <String>[],
      );
      final authProvider = await buildSignedInAuthProvider(unenrolledUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const CreatePostScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('create_post_no_enrolled_courses')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('create_post_submit_button')),
        findsNothing,
      );
    });

    testWidgets(
        'mahasiswa hanya melihat mata kuliah yang diikuti pada dropdown CreatePostScreen',
        (tester) async {
      final singleCourseUser = ownerUser.copyWith(
        enrolledCourseIds: const ['mk-mobile'],
      );
      final authProvider = await buildSignedInAuthProvider(singleCourseUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const CreatePostScreen(
            courseOptions: {
              'mk-mobile': 'Pemrograman Mobile',
              'mk-basdat': 'Basis Data',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('create_post_course_dropdown')));
      await tester.pumpAndSettle();

      expect(find.text('Pemrograman Mobile'), findsWidgets);
      expect(find.text('Basis Data'), findsNothing);
    });

    testWidgets(
        'admin melihat semua mata kuliah pada dropdown CreatePostScreen meski tidak enroll',
        (tester) async {
      final adminNoEnroll = adminUser.copyWith(
        enrolledCourseIds: const <String>[],
      );
      final authProvider = await buildSignedInAuthProvider(adminNoEnroll);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: const CreatePostScreen(
            courseOptions: {
              'mk-mobile': 'Pemrograman Mobile',
              'mk-basdat': 'Basis Data',
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('create_post_course_dropdown')));
      await tester.pumpAndSettle();

      expect(find.text('Pemrograman Mobile'), findsWidgets);
      expect(find.text('Basis Data'), findsWidgets);
    });
  });

  group('DetailPostScreen RBAC Widget Tests', () {
    testWidgets('(a) pemilik post melihat tombol Edit dan Delete',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));

      final authProvider = await buildSignedInAuthProvider(ownerUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: DetailPostScreen(post: samplePosts.first),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail_edit_button')), findsOneWidget);
      expect(find.byKey(const Key('detail_delete_button')), findsOneWidget);
    });

    testWidgets('(b) mahasiswa lain tidak melihat tombol Edit dan Delete',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));

      final authProvider = await buildSignedInAuthProvider(otherUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: DetailPostScreen(post: samplePosts.first),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail_edit_button')), findsNothing);
      expect(find.byKey(const Key('detail_delete_button')), findsNothing);
    });

    testWidgets('(c) admin melihat tombol Edit dan Delete pada post siapa saja',
        (tester) async {
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => Stream<List<PostModel>>.value(samplePosts));

      final authProvider = await buildSignedInAuthProvider(adminUser);
      final postProvider = PostProvider(postService: mockPostService);

      await tester.pumpWidget(
        _wrapWithProviders(
          authProvider: authProvider,
          postProvider: postProvider,
          child: DetailPostScreen(post: samplePosts.first),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('detail_edit_button')), findsOneWidget);
      expect(find.byKey(const Key('detail_delete_button')), findsOneWidget);
    });
  });
}
