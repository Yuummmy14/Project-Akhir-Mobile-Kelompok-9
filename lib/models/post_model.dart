import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/enums/post_category.dart';

/// Model data publikasi informasi perkuliahan sesuai skema koleksi `posts`.
class PostModel {
  const PostModel({
    required this.postId,
    required this.title,
    required this.description,
    required this.category,
    required this.courseId,
    required this.authorId,
    required this.authorName,
    this.deadline,
    required this.createdAt,
    required this.updatedAt,
  });

  final String postId;
  final String title;
  final String description;
  final PostCategory category;
  final String courseId;
  final String authorId;
  final String authorName;
  final DateTime? deadline;
  final DateTime createdAt;
  final DateTime updatedAt;

  static DateTime? _parseOptionalDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  factory PostModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return PostModel.fromMap(data, id: doc.id);
  }

  factory PostModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final now = DateTime.now();
    return PostModel(
      postId: (map[FirestoreConstants.fieldPostId] as String?) ?? id ?? '',
      title: (map[FirestoreConstants.fieldTitle] as String?) ?? '',
      description: (map[FirestoreConstants.fieldDescription] as String?) ?? '',
      category: PostCategory.fromString(
        map[FirestoreConstants.fieldCategory] as String?,
      ),
      courseId: (map[FirestoreConstants.fieldCourseId] as String?) ?? '',
      authorId: (map[FirestoreConstants.fieldAuthorId] as String?) ?? '',
      authorName: (map[FirestoreConstants.fieldAuthorName] as String?) ?? '',
      deadline: _parseOptionalDate(map[FirestoreConstants.fieldDeadline]),
      createdAt:
          _parseOptionalDate(map[FirestoreConstants.fieldCreatedAt]) ?? now,
      updatedAt:
          _parseOptionalDate(map[FirestoreConstants.fieldUpdatedAt]) ?? now,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreConstants.fieldPostId: postId,
      FirestoreConstants.fieldTitle: title,
      FirestoreConstants.fieldDescription: description,
      FirestoreConstants.fieldCategory: category.firestoreValue,
      FirestoreConstants.fieldCourseId: courseId,
      FirestoreConstants.fieldAuthorId: authorId,
      FirestoreConstants.fieldAuthorName: authorName,
      FirestoreConstants.fieldDeadline:
          deadline != null ? Timestamp.fromDate(deadline!) : null,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  PostModel copyWith({
    String? postId,
    String? title,
    String? description,
    PostCategory? category,
    String? courseId,
    String? authorId,
    String? authorName,
    DateTime? deadline,
    bool clearDeadline = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PostModel(
      postId: postId ?? this.postId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      courseId: courseId ?? this.courseId,
      authorId: authorId ?? this.authorId,
      authorName: authorName ?? this.authorName,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PostModel &&
        other.postId == postId &&
        other.title == title &&
        other.description == description &&
        other.category == category &&
        other.courseId == courseId &&
        other.authorId == authorId &&
        other.authorName == authorName &&
        other.deadline == deadline &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(
        postId,
        title,
        description,
        category,
        courseId,
        authorId,
        authorName,
        deadline,
        createdAt,
        updatedAt,
      );

  @override
  String toString() =>
      'PostModel(postId: $postId, title: $title, category: ${category.firestoreValue})';
}
