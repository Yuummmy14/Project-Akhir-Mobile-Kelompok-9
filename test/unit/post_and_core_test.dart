import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/core/exceptions/app_exception.dart';
import 'package:unhaspace/core/extensions/datetime_extension.dart';
import 'package:unhaspace/core/extensions/string_extension.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/services/post_service.dart';

class MockPostService extends Mock implements PostService {}

class FakePostModel extends Fake implements PostModel {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakePostModel());
  });

  group('PostCategory Enhanced Enum', () {
    test('memiliki tepat 6 kategori dengan label dan firestoreValue', () {
      expect(PostCategory.values.length, 6);
      expect(PostCategory.announcement.firestoreValue, 'announcement');
      expect(PostCategory.assignment.firestoreValue, 'assignment');
      expect(PostCategory.schedule.firestoreValue, 'schedule');
      expect(PostCategory.classroom.firestoreValue, 'classroom');
      expect(PostCategory.studyMaterial.firestoreValue, 'studyMaterial');
      expect(PostCategory.other.firestoreValue, 'other');

      expect(PostCategory.announcement.label, 'Pengumuman');
      expect(PostCategory.assignment.label, 'Tugas');
      expect(PostCategory.schedule.label, 'Jadwal');
      expect(PostCategory.classroom.label, 'Ruang Kelas');
      expect(PostCategory.studyMaterial.label, 'Materi Kuliah');
      expect(PostCategory.other.label, 'Lainnya');
    });

    test('fromString mendukung case-insensitive dan fallback ke other', () {
      expect(PostCategory.fromString('announcement'), PostCategory.announcement);
      expect(PostCategory.fromString(' ASSIGNMENT '), PostCategory.assignment);
      expect(PostCategory.fromString('studyMaterial'), PostCategory.studyMaterial);
      expect(PostCategory.fromString('study_material'), PostCategory.studyMaterial);
      expect(PostCategory.fromString(null), PostCategory.other);
      expect(PostCategory.fromString('tidak-dikenal'), PostCategory.other);
    });
  });

  group('DateTimeExtension & StringExtension', () {
    test('formatTanggal dan formatTanggalLengkap memformat tanggal Indonesia', () {
      final date = DateTime(2026, 12, 12, 14, 5);
      expect(date.formatTanggal(), '12 Des 2026');
      expect(date.formatTanggalLengkap(), '12 Des 2026, 14:05');

      final mayDate = DateTime(2026, 5, 1, 9, 30);
      expect(mayDate.formatTanggal(), '1 Mei 2026');
    });

    test('timeAgo mengembalikan label relatif yang tepat', () {
      final now = DateTime(2026, 12, 10, 12, 0, 0);

      expect(
        DateTime(2026, 12, 10, 11, 59, 30).timeAgo(now: now),
        'Baru saja',
      );
      expect(
        DateTime(2026, 12, 10, 12, 5, 0).timeAgo(now: now),
        'Baru saja',
      );
      expect(
        DateTime(2026, 12, 10, 11, 45, 0).timeAgo(now: now),
        '15 menit lalu',
      );
      expect(
        DateTime(2026, 12, 10, 9, 0, 0).timeAgo(now: now),
        '3 jam lalu',
      );
      expect(
        DateTime(2026, 12, 8, 12, 0, 0).timeAgo(now: now),
        '2 hari lalu',
      );
      expect(
        DateTime(2026, 12, 1, 12, 0, 0).timeAgo(now: now),
        '1 Des 2026',
      );
    });

    test('StringExtension capitalize, truncate, dan isBlank bekerja benar', () {
      expect('  unhaspace  '.capitalize(), 'Unhaspace');
      expect(''.capitalize(), '');
      expect('   '.isBlank, isTrue);
      expect('abc'.isBlank, isFalse);
      expect('Halo dunia Flutter'.truncate(10), 'Halo dunia...');
      expect('Singkat'.truncate(20), 'Singkat');
    });
  });

  group('PostModel', () {
    test('toMap dan fromMap konsisten termasuk deadline opsional', () {
      final created = DateTime(2026, 12, 1, 8, 0);
      final updated = DateTime(2026, 12, 1, 9, 0);
      final deadline = DateTime(2026, 12, 15, 23, 59);

      final post = PostModel(
        postId: 'post-1',
        title: 'Tugas Mobile Week 12',
        description: 'Kumpulkan laporan akhir sebelum tenggat.',
        category: PostCategory.assignment,
        courseId: 'mk-mobile',
        authorId: 'uid-1',
        authorName: 'Andi Faiz',
        deadline: deadline,
        createdAt: created,
        updatedAt: updated,
      );

      final map = post.toMap();
      expect(map[FirestoreConstants.fieldPostId], 'post-1');
      expect(map[FirestoreConstants.fieldCategory], 'assignment');
      expect(map[FirestoreConstants.fieldDeadline], isA<Timestamp>());

      final parsed = PostModel.fromMap(map);
      expect(parsed.postId, 'post-1');
      expect(parsed.category, PostCategory.assignment);
      expect(parsed.deadline, deadline);

      final cleared = parsed.copyWith(clearDeadline: true);
      expect(cleared.deadline, isNull);
    });
  });

  group('PostProvider', () {
    late MockPostService mockPostService;
    late StreamController<List<PostModel>> controller;

    final post1 = PostModel(
      postId: 'p1',
      title: 'Perubahan Ruang Pemrograman Mobile',
      description: 'Kelas dipindahkan ke PB-201.',
      category: PostCategory.classroom,
      courseId: 'mk-mobile',
      authorId: 'uid-1',
      authorName: 'Andi',
      createdAt: DateTime(2026, 12, 1, 10, 0),
      updatedAt: DateTime(2026, 12, 1, 10, 0),
    );

    final post2 = PostModel(
      postId: 'p2',
      title: 'Tugas Besar Basis Data',
      description: 'Submit ERD final minggu depan.',
      category: PostCategory.assignment,
      courseId: 'mk-basdat',
      authorId: 'uid-2',
      authorName: 'Budi',
      createdAt: DateTime(2026, 12, 1, 9, 0),
      updatedAt: DateTime(2026, 12, 1, 9, 0),
    );

    setUp(() {
      mockPostService = MockPostService();
      controller = StreamController<List<PostModel>>.broadcast();
      when(() => mockPostService.streamPosts())
          .thenAnswer((_) => controller.stream);
    });

    tearDown(() async {
      await controller.close();
    });

    test('listenToPosts menerima stream dan menyaring filter kategori, course, dan search', () async {
      final provider = PostProvider(postService: mockPostService);
      provider.listenToPosts();
      expect(provider.state.isLoading, isTrue);

      controller.add([post1, post2]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.state.isSuccess, isTrue);
      expect(provider.filteredPosts.length, 2);
      expect(provider.postsByUser('uid-1'), [post1]);
      expect(provider.postsByCourse('mk-basdat'), [post2]);
      expect(provider.getPostById('p2'), post2);

      provider.setCategoryFilter(PostCategory.assignment);
      expect(provider.filteredPosts, [post2]);

      provider.clearFilters();
      provider.setCourseFilter('mk-mobile');
      expect(provider.filteredPosts, [post1]);

      provider.clearFilters();
      provider.setSearchQuery('basis data');
      expect(provider.filteredPosts, [post2]);

      provider.dispose();
    });

    test('createPost, updatePost, deletePost menangani sukses dan FirestoreException', () async {
      when(() => mockPostService.createPost(any())).thenAnswer((_) async => post1);
      when(() => mockPostService.updatePost(any())).thenAnswer((_) async {});
      when(() => mockPostService.deletePost('p1')).thenThrow(
        const FirestoreException('Izin ditolak.', code: 'permission-denied'),
      );

      final provider = PostProvider(postService: mockPostService);

      expect(await provider.createPost(post1), isTrue);
      expect(await provider.updatePost(post1), isTrue);
      expect(await provider.deletePost('p1'), isFalse);
      expect(provider.actionError, 'Izin ditolak.');

      provider.dispose();
    });
  });

  group('DateTimeExtension Calendar & Time Tests', () {
    test('formatJam, isSameDate, dan deadlineCountdown bekerja sesuai ekspektasi', () {
      final now = DateTime(2026, 12, 2, 10, 0);
      final todayLater = DateTime(2026, 12, 2, 23, 59);
      final tomorrow = DateTime(2026, 12, 3, 9, 30);
      final threeDays = DateTime(2026, 12, 5, 14, 5);
      final past = DateTime(2026, 12, 1, 23, 59);

      expect(todayLater.formatJam(), '23:59');
      expect(threeDays.formatJam(), '14:05');
      expect(todayLater.formatTanggalLengkap(), '2 Des 2026, 23:59');
      expect(todayLater.isSameDate(now), isTrue);
      expect(tomorrow.isSameDate(now), isFalse);

      expect(todayLater.deadlineCountdown(now: now), 'Hari ini');
      expect(tomorrow.deadlineCountdown(now: now), 'Besok');
      expect(threeDays.deadlineCountdown(now: now), '3 hari lagi');
      expect(past.deadlineCountdown(now: now), 'Sudah lewat');
    });
  });
}
