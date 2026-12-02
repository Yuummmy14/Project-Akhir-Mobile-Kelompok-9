import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/exceptions/app_exception.dart';
import '../models/course_model.dart';

/// Layanan CRUD, streaming, dan seeding awal koleksi `courses` di Cloud Firestore.
class CourseService {
  CourseService([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _coursesRef =>
      _db.collection(FirestoreConstants.coursesCollection);

  /// Daftar mata kuliah awal Unhas untuk seeding cepat oleh Admin.
  static const List<CourseModel> initialCourses = [
    CourseModel(
      courseId: 'mk-mobile',
      courseCode: 'IF3201',
      courseName: 'Pemrograman Mobile',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-rpl',
      courseCode: 'IF3102',
      courseName: 'Rekayasa Perangkat Lunak',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-basdat',
      courseCode: 'IF2203',
      courseName: 'Basis Data',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-ai',
      courseCode: 'IF3105',
      courseName: 'Kecerdasan Buatan',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-jarkom',
      courseCode: 'IF2204',
      courseName: 'Jaringan Komputer',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-so',
      courseCode: 'IF2106',
      courseName: 'Sistem Operasi',
      programStudy: 'Teknik Informatika',
    ),
    CourseModel(
      courseId: 'mk-si-enterprise',
      courseCode: 'SI3101',
      courseName: 'Sistem Informasi Enterprise',
      programStudy: 'Sistem Informasi',
    ),
    CourseModel(
      courseId: 'mk-si-manpro',
      courseCode: 'SI3204',
      courseName: 'Manajemen Proyek Sistem Informasi',
      programStudy: 'Sistem Informasi',
    ),
    CourseModel(
      courseId: 'mk-te-mikro',
      courseCode: 'EL2201',
      courseName: 'Sistem Mikroprosesor',
      programStudy: 'Teknik Elektro',
    ),
    CourseModel(
      courseId: 'mk-te-kendali',
      courseCode: 'EL3102',
      courseName: 'Sistem Kendali Dasar',
      programStudy: 'Teknik Elektro',
    ),
  ];

  /// Stream daftar mata kuliah secara *real-time* terurut berdasarkan `courseName`.
  Stream<List<CourseModel>> streamCourses() {
    return _coursesRef
        .orderBy(FirestoreConstants.fieldCourseName)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CourseModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Menambahkan mata kuliah baru ke koleksi `courses`.
  Future<CourseModel> createCourse(CourseModel course) async {
    try {
      final docRef = course.courseId.trim().isNotEmpty
          ? _coursesRef.doc(course.courseId.trim())
          : _coursesRef.doc();
      final newCourse = course.copyWith(
        courseId: docRef.id,
        courseCode: course.courseCode.trim().toUpperCase(),
        courseName: course.courseName.trim(),
        programStudy: course.programStudy.trim(),
      );
      await docRef.set(newCourse.toMap());
      return newCourse;
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal menambah mata kuliah: $e');
    }
  }

  /// Memperbarui data mata kuliah.
  Future<void> updateCourse(CourseModel course) async {
    try {
      await _coursesRef.doc(course.courseId).update({
        FirestoreConstants.fieldCourseName: course.courseName.trim(),
        FirestoreConstants.fieldCourseCode:
            course.courseCode.trim().toUpperCase(),
        FirestoreConstants.fieldProgramStudy: course.programStudy.trim(),
      });
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui mata kuliah: $e');
    }
  }

  /// Menghapus mata kuliah berdasarkan [courseId].
  Future<void> deleteCourse(String courseId) async {
    try {
      await _coursesRef.doc(courseId).delete();
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal menghapus mata kuliah: $e');
    }
  }

  /// Mengisi data awal mata kuliah dari [initialCourses] yang belum ada di koleksi `courses`.
  /// Mengembalikan jumlah dokumen baru yang berhasil ditambahkan.
  Future<int> seedInitialCourses() async {
    try {
      final existing = await _coursesRef.get();
      final existingIds = existing.docs.map((doc) => doc.id).toSet();
      final missingCourses = initialCourses
          .where((course) => !existingIds.contains(course.courseId))
          .toList();

      if (missingCourses.isEmpty) {
        return 0;
      }

      final batch = _db.batch();
      for (final course in missingCourses) {
        batch.set(_coursesRef.doc(course.courseId), course.toMap());
      }
      await batch.commit();
      return missingCourses.length;
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal mengisi data awal mata kuliah: $e');
    }
  }
}
