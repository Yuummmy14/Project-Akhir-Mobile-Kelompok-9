import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/enums/user_role.dart';
import '../core/exceptions/app_exception.dart';
import '../models/user_model.dart';

/// Layanan manajemen dokumen profil pengguna pada Cloud Firestore.
class UserService {
  UserService([this._firestore]);

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection(FirestoreConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _postsRef =>
      _db.collection(FirestoreConstants.postsCollection);

  /// Menyimpan profil pengguna baru ke koleksi `users` dengan role default `mahasiswa`.
  Future<void> createUser(UserModel user) async {
    try {
      final safeUser = user.copyWith(role: UserRole.mahasiswa);
      await _usersRef.doc(safeUser.uid).set(safeUser.toMap());
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal menyimpan profil pengguna: $e');
    }
  }

  /// Mengambil profil pengguna berdasarkan [uid].
  Future<UserModel?> getUserById(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromFirestore(doc);
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memuat profil pengguna: $e');
    }
  }

  /// Memperbarui token FCM perangkat pada dokumen `users/{uid}`.
  Future<void> updateFcmToken(String uid, String? token) async {
    try {
      await _usersRef.doc(uid).update({
        FirestoreConstants.fieldFcmToken: token,
      });
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui token notifikasi: $e');
    }
  }

  /// Memperbarui daftar mata kuliah yang diikuti (`enrolledCourseIds`) pada `users/{uid}`.
  Future<void> updateEnrolledCourses(String uid, List<String> courseIds) async {
    try {
      await _usersRef.doc(uid).update({
        FirestoreConstants.fieldEnrolledCourseIds: courseIds,
      });
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui mata kuliah yang diikuti: $e');
    }
  }

  /// Memperbarui nama tampilan pengguna dan menyinkronkan field `authorName`
  /// pada seluruh postingan lama milik pengguna tersebut melalui batch update.
  Future<void> updateUserName(String uid, String newName) async {
    final trimmedName = newName.trim();
    try {
      await _usersRef.doc(uid).update({
        FirestoreConstants.fieldName: trimmedName,
      });

      final postsSnapshot = await _postsRef
          .where(FirestoreConstants.fieldAuthorId, isEqualTo: uid)
          .get();

      if (postsSnapshot.docs.isEmpty) return;

      const batchLimit = 450;
      for (var i = 0; i < postsSnapshot.docs.length; i += batchLimit) {
        final end = (i + batchLimit < postsSnapshot.docs.length)
            ? i + batchLimit
            : postsSnapshot.docs.length;
        final batch = _db.batch();
        for (final doc in postsSnapshot.docs.sublist(i, end)) {
          batch.update(doc.reference, {
            FirestoreConstants.fieldAuthorName: trimmedName,
          });
        }
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw FirestoreException.fromFirebaseCode(e.code);
    } catch (e) {
      throw FirestoreException('Gagal memperbarui nama tampilan: $e');
    }
  }
}
