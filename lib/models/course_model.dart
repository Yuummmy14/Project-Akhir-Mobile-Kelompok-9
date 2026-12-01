import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';

/// Model data mata kuliah sesuai skema koleksi `courses` pada PRD v2.0.
class CourseModel {
  const CourseModel({
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.programStudy,
  });

  final String courseId;
  final String courseName;
  final String courseCode;
  final String programStudy;

  String get displayLabel =>
      courseCode.isEmpty ? courseName : '$courseCode - $courseName';

  factory CourseModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return CourseModel.fromMap(data, id: doc.id);
  }

  factory CourseModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return CourseModel(
      courseId:
          (map[FirestoreConstants.fieldCourseId] as String?) ?? id ?? '',
      courseName: (map[FirestoreConstants.fieldCourseName] as String?) ?? '',
      courseCode: (map[FirestoreConstants.fieldCourseCode] as String?) ?? '',
      programStudy:
          (map[FirestoreConstants.fieldProgramStudy] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreConstants.fieldCourseId: courseId,
      FirestoreConstants.fieldCourseName: courseName,
      FirestoreConstants.fieldCourseCode: courseCode,
      FirestoreConstants.fieldProgramStudy: programStudy,
    };
  }

  CourseModel copyWith({
    String? courseId,
    String? courseName,
    String? courseCode,
    String? programStudy,
  }) {
    return CourseModel(
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      programStudy: programStudy ?? this.programStudy,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CourseModel &&
        other.courseId == courseId &&
        other.courseName == courseName &&
        other.courseCode == courseCode &&
        other.programStudy == programStudy;
  }

  @override
  int get hashCode =>
      Object.hash(courseId, courseName, courseCode, programStudy);

  @override
  String toString() =>
      'CourseModel(courseId: $courseId, courseCode: $courseCode, courseName: $courseName)';
}
