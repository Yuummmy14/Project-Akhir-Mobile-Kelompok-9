import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/enums/post_category.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/models/holiday_model.dart';
import 'package:unhaspace/models/post_model.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/providers/holiday_provider.dart';
import 'package:unhaspace/providers/post_provider.dart';
import 'package:unhaspace/screens/calendar/academic_calendar_screen.dart';
import 'package:unhaspace/services/course_service.dart';
import 'package:unhaspace/services/holiday_api_service.dart';
import 'package:unhaspace/services/post_service.dart';

class _MockPostService extends Mock implements PostService {}

class _MockHolidayApiService extends Mock implements HolidayApiService {}

class _MockCourseService extends Mock implements CourseService {}

void main() {
  testWidgets(
      'AcademicCalendarScreen menampilkan kalender, agenda hari terpilih, dan filter matkul',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final todayDeadline = DateTime(now.year, now.month, now.day, 23, 59);
    final tomorrowDeadline = todayDeadline.add(const Duration(days: 1));

    final mockPostService = _MockPostService();
    final mockHolidayApi = _MockHolidayApiService();
    final mockCourseService = _MockCourseService();

    final postMyCourse = PostModel(
      postId: 'p-1',
      title: 'Kuis Pemrograman Mobile',
      description: 'Kuis di ruang lab',
      category: PostCategory.assignment,
      courseId: 'mk-mobile',
      authorId: 'u1',
      authorName: 'PJ Mobile',
      deadline: todayDeadline,
      createdAt: now,
      updatedAt: now,
    );

    final postOtherCourse = PostModel(
      postId: 'p-2',
      title: 'Presentasi Basis Data',
      description: 'Kelompok 1-4',
      category: PostCategory.schedule,
      courseId: 'mk-basdat',
      authorId: 'u2',
      authorName: 'PJ Basdat',
      deadline: tomorrowDeadline,
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockPostService.streamPosts()).thenAnswer(
      (_) => Stream<List<PostModel>>.value([postMyCourse, postOtherCourse]),
    );
    when(() => mockHolidayApi.fetchHolidaysByYear(any())).thenAnswer(
      (_) async => [
        HolidayModel(
          date: DateTime(now.year, now.month, now.day),
          localName: 'Hari Libur Kampus',
          name: 'Campus Holiday',
          countryCode: 'ID',
          types: const ['Public'],
        ),
      ],
    );
    when(() => mockCourseService.streamCourses()).thenAnswer(
      (_) => Stream<List<CourseModel>>.value([
        const CourseModel(
          courseId: 'mk-mobile',
          courseCode: 'IF3201',
          courseName: 'Pemrograman Mobile',
          programStudy: 'Teknik Informatika',
        ),
        const CourseModel(
          courseId: 'mk-basdat',
          courseCode: 'IF2203',
          courseName: 'Basis Data',
          programStudy: 'Teknik Informatika',
        ),
      ]),
    );

    final postProvider = PostProvider(postService: mockPostService)
      ..listenToPosts();
    final holidayProvider = HolidayProvider(apiService: mockHolidayApi);
    final courseProvider = CourseProvider(courseService: mockCourseService)
      ..listenToCourses();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PostProvider>.value(value: postProvider),
          ChangeNotifierProvider<HolidayProvider>.value(value: holidayProvider),
          ChangeNotifierProvider<CourseProvider>.value(value: courseProvider),
        ],
        child: const MaterialApp(
          home: AcademicCalendarScreen(
            enrolledCourseIds: ['mk-mobile'],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kalender Akademik'), findsOneWidget);
    expect(find.text('Hari Libur Kampus'), findsOneWidget);
    expect(find.text('Kuis Pemrograman Mobile'), findsWidgets);
    expect(find.text('23:59'), findsWidgets);

    // Dalam mode Matkul Saya, Presentasi Basis Data tidak tampil
    expect(find.text('Presentasi Basis Data'), findsNothing);

    // Tap filter Semua Info -> Presentasi Basis Data tampil di daftar mendatang
    await tester.tap(find.byKey(const Key('calendar_filter_all')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Presentasi Basis Data'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Presentasi Basis Data'), findsOneWidget);

    postProvider.dispose();
    courseProvider.dispose();
  });
}
