import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/exceptions/app_exception.dart';
import '../models/post_model.dart';

/// Layanan CRUD dan streaming *real-time* koleksi `posts` pada Cloud Firestore.
class PostService {
  PostService([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _postsRef =>
      _db.collection(FirestoreConstants.postsCollection);

  /// Stream publikasi secara *real-time* terurut dari yang terbaru (`createdAt` DESC).
  Stream<List<PostModel>> streamPosts() {
    return _postsRef
        .orderBy(FirestoreConstants.fieldCreatedAt, descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PostModel.fromFirestore(doc))
              .toList(),
        );
  }

  /// Membuat publikasi baru dengan ID dokumen otomatis dari Firestore.
  Future<PostModel> createPost(PostModel post) async {
    try {
      final docRef = _postsRef.doc();
      final now = DateTime.now();
      final newPost = post.copyWith(
        postId: docRef.id,
        createdAt: now,
        updatedAt: now,
      );
      await docRef.set(newPost.toMap());
      return newPost;
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal membuat publikasi: $e');
    }
  }

  /// Memperbarui isi publikasi dan memperbarui `updatedAt`.
  Future<void> updatePost(PostModel post) async {
    try {
      await _postsRef.doc(post.postId).update({
        FirestoreConstants.fieldTitle: post.title.trim(),
        FirestoreConstants.fieldDescription: post.description.trim(),
        FirestoreConstants.fieldCategory: post.category.firestoreValue,
        FirestoreConstants.fieldCourseId: post.courseId,
        FirestoreConstants.fieldDeadline: post.deadline != null
            ? Timestamp.fromDate(post.deadline!)
            : null,
        FirestoreConstants.fieldUpdatedAt: Timestamp.now(),
      });
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui publikasi: $e');
    }
  }

  /// Menghapus dokumen publikasi berdasarkan [postId].
  Future<void> deletePost(String postId) async {
    try {
      await _postsRef.doc(postId).delete();
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal menghapus publikasi: $e');
    }
  }
}
