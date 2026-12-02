import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/core/exceptions/app_exception.dart';
import 'package:unhaspace/models/course_model.dart';
import 'package:unhaspace/providers/course_provider.dart';
import 'package:unhaspace/services/course_service.dart';

class MockCourseService extends Mock implements CourseService {}

class FakeCourseModel extends Fake implements CourseModel {}

void main() {
  setUpAll(() {
    registerFallbackValue(FakeCourseModel());
  });

  group('CourseModel', () {
    test('toMap, fromMap, dan displayLabel konsisten', () {
      const course = CourseModel(
        courseId: 'mk-mobile',
        courseCode: 'IF3201',
        courseName: 'Pemrograman Mobile',
        programStudy: 'Teknik Informatika',
      );

      expect(course.displayLabel, 'IF3201 - Pemrograman Mobile');

      final map = course.toMap();
      expect(map[FirestoreConstants.fieldCourseId], 'mk-mobile');
      expect(map[FirestoreConstants.fieldCourseCode], 'IF3201');
      expect(map[FirestoreConstants.fieldCourseName], 'Pemrograman Mobile');
      expect(map[FirestoreConstants.fieldProgramStudy], 'Teknik Informatika');

      final parsed = CourseModel.fromMap(map);
      expect(parsed, course);
    });
  });

  group('CourseProvider', () {
    late MockCourseService mockCourseService;
    late StreamController<List<CourseModel>> controller;

    const course1 = CourseModel(
      courseId: 'mk-mobile',
      courseCode: 'IF3201',
      courseName: 'Pemrograman Mobile',
      programStudy: 'Teknik Informatika',
    );
    const course2 = CourseModel(
      courseId: 'mk-basdat',
      courseCode: 'IF2203',
      courseName: 'Basis Data',
      programStudy: 'Teknik Informatika',
    );
    const course3 = CourseModel(
      courseId: 'mk-si',
      courseCode: 'SI3101',
      courseName: 'Sistem Informasi Enterprise',
      programStudy: 'Sistem Informasi',
    );

    setUp(() {
      mockCourseService = MockCourseService();
      controller = StreamController<List<CourseModel>>.broadcast();
      when(() => mockCourseService.streamCourses())
          .thenAnswer((_) => controller.stream);
    });

    tearDown(() async {
      await controller.close();
    });

    test('listenToCourses memuat stream dan helper lookup bekerja akurat',
        () async {
      final provider = CourseProvider(courseService: mockCourseService);
      provider.listenToCourses();
      expect(provider.state.isLoading, isTrue);

      controller.add([course1, course2, course3]);
      await Future<void>.delayed(Duration.zero);

      expect(provider.state.isSuccess, isTrue);
      expect(provider.courses.length, 3);
      expect(provider.getCourseById('mk-mobile'), course1);
      expect(provider.getCourseById('tidak-ada'), isNull);
      expect(provider.getCourseNameById('mk-basdat'), 'Basis Data');
      expect(provider.availableProgramStudies, [
        'Sistem Informasi',
        'Teknik Informatika',
      ]);
      expect(
        provider.coursesByProgramStudy('sistem informasi'),
        [course3],
      );
      expect(
        provider.prioritizedCourseOptions(['mk-si']).keys.first,
        'mk-si',
      );
      expect(provider.enrolledCourseOptions(const <String>[]), isEmpty);
      expect(provider.enrolledCourseOptions(['mk-si']), {
        'mk-si': 'Sistem Informasi Enterprise',
      });
      expect(provider.courseOptionsMap, {
        'mk-mobile': 'Pemrograman Mobile',
        'mk-basdat': 'Basis Data',
        'mk-si': 'Sistem Informasi Enterprise',
      });

      provider.dispose();
    });

    test('createCourse, updateCourse, deleteCourse, dan seedInitialCourses menangani sukses dan error',
        () async {
      when(() => mockCourseService.createCourse(any()))
          .thenAnswer((_) async => course1);
      when(() => mockCourseService.updateCourse(any()))
          .thenAnswer((_) async {});
      when(() => mockCourseService.deleteCourse('mk-mobile')).thenThrow(
        const FirestoreException('Akses ditolak.', code: 'permission-denied'),
      );
      when(() => mockCourseService.seedInitialCourses())
          .thenAnswer((_) async => 6);

      final provider = CourseProvider(courseService: mockCourseService);

      expect(await provider.createCourse(course1), isTrue);
      expect(await provider.updateCourse(course1), isTrue);
      expect(await provider.seedInitialCourses(), 6);
      expect(await provider.deleteCourse('mk-mobile'), isFalse);
      expect(provider.actionError, 'Akses ditolak.');

      provider.dispose();
    });
  });
}
