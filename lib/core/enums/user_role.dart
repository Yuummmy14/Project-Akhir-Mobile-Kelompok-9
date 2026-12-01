import '../constants/firestore_constants.dart';

/// Enhanced Enum peran otorisasi pengguna (RBAC) UNHASPACE.
enum UserRole {
  mahasiswa(
    firestoreValue: FirestoreConstants.roleMahasiswa,
    label: 'Mahasiswa',
    canManageCourses: false,
    canDeleteAnyPost: false,
  ),
  admin(
    firestoreValue: FirestoreConstants.roleAdmin,
    label: 'Administrator',
    canManageCourses: true,
    canDeleteAnyPost: true,
  );

  const UserRole({
    required this.firestoreValue,
    required this.label,
    required this.canManageCourses,
    required this.canDeleteAnyPost,
  });

  final String firestoreValue;
  final String label;
  final bool canManageCourses;
  final bool canDeleteAnyPost;

  bool get isAdmin => this == UserRole.admin;
  bool get isMahasiswa => this == UserRole.mahasiswa;

  /// Memeriksa apakah peran ini berhak mengedit/menghapus publikasi tertentu.
  bool canModifyPost({
    required String currentUid,
    required String postAuthorId,
  }) {
    if (canDeleteAnyPost) return true;
    return currentUid.isNotEmpty && currentUid == postAuthorId;
  }

  /// Konversi nilai string dari Firestore menjadi [UserRole].
  /// Default aman adalah [UserRole.mahasiswa].
  static UserRole fromString(String? value) {
    if (value == null) return UserRole.mahasiswa;
    final normalized = value.trim().toLowerCase();
    for (final role in UserRole.values) {
      if (role.firestoreValue == normalized) {
        return role;
      }
    }
    return UserRole.mahasiswa;
  }
}
