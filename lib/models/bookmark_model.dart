import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';

/// Model data bookmark publikasi sesuai skema koleksi `bookmarks` pada PRD v2.0.
class BookmarkModel {
  const BookmarkModel({
    required this.bookmarkId,
    required this.userId,
    required this.postId,
    required this.savedAt,
  });

  final String bookmarkId;
  final String userId;
  final String postId;
  final DateTime savedAt;

  /// Format ID dokumen wajib pada Cloud Firestore: `userId_postId`.
  static String buildId({
    required String userId,
    required String postId,
  }) =>
      '${userId}_$postId';

  factory BookmarkModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return BookmarkModel.fromMap(data, id: doc.id);
  }

  factory BookmarkModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawSavedAt = map[FirestoreConstants.fieldSavedAt];
    DateTime parsedSavedAt;
    if (rawSavedAt is Timestamp) {
      parsedSavedAt = rawSavedAt.toDate();
    } else if (rawSavedAt is DateTime) {
      parsedSavedAt = rawSavedAt;
    } else if (rawSavedAt is String) {
      parsedSavedAt = DateTime.tryParse(rawSavedAt) ?? DateTime.now();
    } else {
      parsedSavedAt = DateTime.now();
    }

    final userId = (map[FirestoreConstants.fieldUserId] as String?) ?? '';
    final postId = (map[FirestoreConstants.fieldPostId] as String?) ?? '';
    final bookmarkId = (map[FirestoreConstants.fieldBookmarkId] as String?) ??
        id ??
        buildId(userId: userId, postId: postId);

    return BookmarkModel(
      bookmarkId: bookmarkId,
      userId: userId,
      postId: postId,
      savedAt: parsedSavedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreConstants.fieldBookmarkId: bookmarkId,
      FirestoreConstants.fieldUserId: userId,
      FirestoreConstants.fieldPostId: postId,
      FirestoreConstants.fieldSavedAt: Timestamp.fromDate(savedAt),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BookmarkModel &&
        other.bookmarkId == bookmarkId &&
        other.userId == userId &&
        other.postId == postId &&
        other.savedAt == savedAt;
  }

  @override
  int get hashCode => Object.hash(bookmarkId, userId, postId, savedAt);

  @override
  String toString() =>
      'BookmarkModel(bookmarkId: $bookmarkId, userId: $userId, postId: $postId)';
}
