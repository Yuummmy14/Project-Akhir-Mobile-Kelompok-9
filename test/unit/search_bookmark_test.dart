import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/models/bookmark_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/providers/bookmark_provider.dart';
import 'package:unhaspace/screens/search/search_screen.dart';
import 'package:unhaspace/services/bookmark_service.dart';

class MockBookmarkService extends Mock implements BookmarkService {}

void main() {
  group('BookmarkModel', () {
    test('buildId, toMap, dan fromMap menggunakan format userId_postId', () {
      final id = BookmarkModel.buildId(userId: 'u1', postId: 'p1');
      expect(id, 'u1_p1');

      final savedAt = DateTime(2026, 12, 1, 14, 0);
      final model = BookmarkModel(
        bookmarkId: id,
        userId: 'u1',
        postId: 'p1',
        savedAt: savedAt,
      );

      final map = model.toMap();
      expect(map[FirestoreConstants.fieldBookmarkId], 'u1_p1');
      expect(map[FirestoreConstants.fieldUserId], 'u1');
      expect(map[FirestoreConstants.fieldPostId], 'p1');

      final parsed = BookmarkModel.fromMap(map);
      expect(parsed, model);
    });
  });

  group('filterPosts Higher-Order Function', () {
    final posts = [
      PostModel(
        postId: 'p1',
        title: 'Pengumuman Kuliah Pengganti Mobile',
        description: 'Hari Jumat.',
        category: PostCategory.announcement,
        courseId: 'mk-mobile',
        authorId: 'u1',
        authorName: 'Andi',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
      PostModel(
        postId: 'p2',
        title: 'Tugas Normalisasi Basis Data',
        description: 'Kumpulkan di Sikola.',
        category: PostCategory.assignment,
        courseId: 'mk-basdat',
        authorId: 'u2',
        authorName: 'Budi',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
    ];

    test('menyaring kombinasi query case-insensitive, kategori, dan mata kuliah',
        () {
      expect(filterPosts(posts: posts, query: 'mobile').length, 1);
      expect(
        filterPosts(posts: posts, category: PostCategory.assignment).first.postId,
        'p2',
      );
      expect(
        filterPosts(
          posts: posts,
          query: 'tugas',
          category: PostCategory.assignment,
          courseId: 'mk-basdat',
        ).length,
        1,
      );
      expect(
        filterPosts(
          posts: posts,
          query: 'tugas',
          courseId: 'mk-mobile',
        ),
        isEmpty,
      );
    });
  });

  group('BookmarkProvider', () {
    late MockBookmarkService mockBookmarkService;
    late StreamController<List<BookmarkModel>> controller;

    final postWithDeadline = PostModel(
      postId: 'p1',
      title: 'Tugas Akhir Mobile',
      description: 'Submit tepat waktu.',
      category: PostCategory.assignment,
      courseId: 'mk-mobile',
      authorId: 'u1',
      authorName: 'Andi',
      deadline: DateTime(2026, 12, 20),
      createdAt: DateTime(2026, 12, 1),
      updatedAt: DateTime(2026, 12, 1),
    );

    setUp(() {
      mockBookmarkService = MockBookmarkService();
      controller = StreamController<List<BookmarkModel>>.broadcast();
      when(() => mockBookmarkService.streamUserBookmarks('u1'))
          .thenAnswer((_) => controller.stream);
    });

    tearDown(() async {
      await controller.close();
    });

    test('toggleBookmark memanggil scheduleReminder saat disimpan dan cancelReminder saat dihapus',
        () async {
      String? scheduledPostId;
      String? cancelledPostId;

      when(
        () => mockBookmarkService.toggleBookmark(
          userId: 'u1',
          postId: 'p1',
          isCurrentlyBookmarked: any(named: 'isCurrentlyBookmarked'),
        ),
      ).thenAnswer((_) async {});

      final provider = BookmarkProvider(
        bookmarkService: mockBookmarkService,
        onScheduleReminder: ({
          required String postId,
          required String title,
          required DateTime deadline,
        }) async {
          scheduledPostId = postId;
        },
        onCancelReminder: (postId) async {
          cancelledPostId = postId;
        },
      );

      provider.listenToBookmarks('u1');
      controller.add(const <BookmarkModel>[]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.isBookmarked('p1'), isFalse);

      await provider.toggleBookmark(userId: 'u1', post: postWithDeadline);
      expect(scheduledPostId, 'p1');

      controller.add([
        BookmarkModel(
          bookmarkId: 'u1_p1',
          userId: 'u1',
          postId: 'p1',
          savedAt: DateTime(2026, 12, 1),
        ),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(provider.isBookmarked('p1'), isTrue);

      await provider.toggleBookmark(userId: 'u1', post: postWithDeadline);
      expect(cancelledPostId, 'p1');

      provider.dispose();
    });
  });
}
