import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/exceptions/app_exception.dart';
import '../models/bookmark_model.dart';

/// Layanan penyimpanan dan streaming koleksi `bookmarks` pada Cloud Firestore (`FR-09`).
class BookmarkService {
  BookmarkService([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _bookmarksRef =>
      _db.collection(FirestoreConstants.bookmarksCollection);

  /// Stream daftar bookmark milik [userId] terurut dari yang terbaru disimpan.
  Stream<List<BookmarkModel>> streamUserBookmarks(String userId) {
    return _bookmarksRef
        .where(FirestoreConstants.fieldUserId, isEqualTo: userId)
        .orderBy(FirestoreConstants.fieldSavedAt, descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BookmarkModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Menambah atau menghapus bookmark dengan format ID dokumen wajib `userId_postId`.
  Future<void> toggleBookmark({
    required String userId,
    required String postId,
    required bool isCurrentlyBookmarked,
  }) async {
    final bookmarkId = BookmarkModel.buildId(userId: userId, postId: postId);
    try {
      if (isCurrentlyBookmarked) {
        await _bookmarksRef.doc(bookmarkId).delete();
      } else {
        final bookmark = BookmarkModel(
          bookmarkId: bookmarkId,
          userId: userId,
          postId: postId,
          savedAt: DateTime.now(),
        );
        await _bookmarksRef.doc(bookmarkId).set(bookmark.toMap());
      }
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui bookmark: $e');
    }
  }

  /// Menghapus bookmark secara eksplisit berdasarkan [userId] dan [postId].
  Future<void> removeBookmark({
    required String userId,
    required String postId,
  }) async {
    final bookmarkId = BookmarkModel.buildId(userId: userId, postId: postId);
    try {
      await _bookmarksRef.doc(bookmarkId).delete();
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal menghapus bookmark: $e');
    }
  }
}
