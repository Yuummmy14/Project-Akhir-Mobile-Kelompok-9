import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/exceptions/app_exception.dart';
import '../core/state/api_state.dart';
import '../models/course_model.dart';
import '../services/course_service.dart';

/// Provider manajemen daftar mata kuliah dan CRUD admin (`FR-08`, `FR-14`).
class CourseProvider extends ChangeNotifier {
  CourseProvider({CourseService? courseService})
      : _courseService = courseService ?? CourseService();

  final CourseService _courseService;

  ApiState<List<CourseModel>> _state = const ApiState.initial();
  StreamSubscription<List<CourseModel>>? _subscription;

  bool _isSubmitting = false;
  String? _actionError;

  ApiState<List<CourseModel>> get state => _state;
  List<CourseModel> get courses => _state.data ?? const <CourseModel>[];
  bool get isSubmitting => _isSubmitting;
  String? get actionError => _actionError;

  /// Peta `{courseId: courseName}` untuk dropdown dan resolver nama mata kuliah.
  Map<String, String> get courseOptionsMap => {
        for (final course in courses) course.courseId: course.courseName,
      };

  /// Daftar program studi unik yang tersedia pada koleksi `courses` (terurut abjad).
  List<String> get availableProgramStudies {
    final prodiSet = courses
        .map((c) => c.programStudy.trim())
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return prodiSet;
  }

  /// Menyaring mata kuliah berdasarkan [programStudy] (case-insensitive).
  List<CourseModel> coursesByProgramStudy(String? programStudy) {
    final normalized = programStudy?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return courses;
    return courses
        .where((c) => c.programStudy.trim().toLowerCase() == normalized)
        .toList();
  }

  /// Mengembalikan peta `{courseId: courseName}` khusus mata kuliah yang diikuti.
  Map<String, String> enrolledCourseOptions(List<String> enrolledCourseIds) {
    if (enrolledCourseIds.isEmpty) return const <String, String>{};
    final enrolledSet = enrolledCourseIds.toSet();
    return {
      for (final course in courses.where((c) => enrolledSet.contains(c.courseId)))
        course.courseId: course.courseName,
    };
  }

  /// Mengembalikan peta `{courseId: courseName}` dengan mata kuliah yang diikuti
  /// berada di urutan paling atas untuk dropdown `CreatePostScreen`.
  Map<String, String> prioritizedCourseOptions(List<String> enrolledCourseIds) {
    if (enrolledCourseIds.isEmpty) return courseOptionsMap;
    final enrolledSet = enrolledCourseIds.toSet();
    final enrolled = courses.where((c) => enrolledSet.contains(c.courseId));
    final others = courses.where((c) => !enrolledSet.contains(c.courseId));
    return {
      for (final course in [...enrolled, ...others])
        course.courseId: course.courseName,
    };
  }

  /// Mencari [CourseModel] berdasarkan [courseId] menggunakan higher-order function.
  CourseModel? getCourseById(String courseId) {
    if (courseId.isEmpty) return null;
    final matches = courses.where((course) => course.courseId == courseId);
    return matches.isEmpty ? null : matches.first;
  }

  /// Mengambil nama mata kuliah berdasarkan [courseId].
  String? getCourseNameById(String courseId) =>
      getCourseById(courseId)?.courseName;

  /// Berlangganan stream `courses` secara *real-time*.
  void listenToCourses() {
    if (_subscription != null) return;

    _state = ApiState.loading(_state.data);
    notifyListeners();

    _subscription = _courseService.streamCourses().listen(
      (courseList) {
        _state = ApiState.success(courseList);
        notifyListeners();
      },
      onError: (Object error) {
        final message = error is AppException
            ? error.message
            : 'Gagal memuat daftar mata kuliah.';
        _state = ApiState.error(message, _state.data);
        notifyListeners();
      },
    );
  }

  /// Memulai ulang stream mata kuliah (*pull-to-refresh*).
  Future<void> refreshCourses() async {
    await _subscription?.cancel();
    _subscription = null;
    listenToCourses();
  }

  Future<bool> createCourse(CourseModel course) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _courseService.createCourse(course);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal menambah mata kuliah: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCourse(CourseModel course) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _courseService.updateCourse(course);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal memperbarui mata kuliah: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCourse(String courseId) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _courseService.deleteCourse(courseId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal menghapus mata kuliah: $e';
      notifyListeners();
      return false;
    }
  }

  Future<int> seedInitialCourses() async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      final count = await _courseService.seedInitialCourses();
      _isSubmitting = false;
      notifyListeners();
      return count;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return -1;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal mengisi data awal mata kuliah: $e';
      notifyListeners();
      return -1;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
