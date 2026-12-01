/// Kelas dasar custom exception UNHASPACE (konsep Advance Dart: Custom Exceptions).
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => code == null ? message : '$message ($code)';
}

/// Exception untuk kegagalan autentikasi Firebase Auth.
class AuthFailureException extends AppException {
  const AuthFailureException(super.message, {super.code});

  factory AuthFailureException.fromFirebaseCode(String code) {
    switch (code) {
      case 'user-not-found':
        return AuthFailureException(
          'Akun dengan email tersebut tidak ditemukan.',
          code: code,
        );
      case 'wrong-password':
        return AuthFailureException(
          'Kata sandi yang dimasukkan salah.',
          code: code,
        );
      case 'invalid-credential':
        return AuthFailureException(
          'Email atau kata sandi tidak valid.',
          code: code,
        );
      case 'email-already-in-use':
        return AuthFailureException(
          'Email sudah terdaftar. Silakan gunakan email lain atau login.',
          code: code,
        );
      case 'weak-password':
        return AuthFailureException(
          'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.',
          code: code,
        );
      case 'invalid-email':
        return AuthFailureException(
          'Format alamat email tidak valid.',
          code: code,
        );
      case 'user-disabled':
        return AuthFailureException(
          'Akun ini telah dinonaktifkan. Hubungi administrator.',
          code: code,
        );
      case 'too-many-requests':
        return AuthFailureException(
          'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.',
          code: code,
        );
      case 'network-request-failed':
        return AuthFailureException(
          'Koneksi internet bermasalah. Periksa jaringan Anda.',
          code: code,
        );
      case 'operation-not-allowed':
        return AuthFailureException(
          'Metode autentikasi ini belum diaktifkan pada server.',
          code: code,
        );
      default:
        return AuthFailureException(
          'Terjadi kesalahan autentikasi. Silakan coba lagi.',
          code: code,
        );
    }
  }
}

/// Exception untuk kegagalan pemanggilan REST API eksternal (mis. Nager.Date Public Holidays API).
class ApiException extends AppException {
  const ApiException(super.message, {this.statusCode, super.code});

  final int? statusCode;

  factory ApiException.fromStatusCode(int statusCode) {
    if (statusCode == 400) {
      return ApiException(
        'Permintaan ke server layanan tidak valid.',
        statusCode: statusCode,
        code: 'bad-request',
      );
    }
    if (statusCode == 429) {
      return ApiException(
        'Batas permintaan API tercapai. Coba lagi beberapa saat.',
        statusCode: statusCode,
        code: 'rate-limited',
      );
    }
    if (statusCode >= 500) {
      return ApiException(
        'Server layanan sedang mengalami gangguan.',
        statusCode: statusCode,
        code: 'server-error',
      );
    }
    return ApiException(
      'Gagal mengambil data dari server (kode $statusCode).',
      statusCode: statusCode,
      code: 'http-error',
    );
  }
}

/// Exception untuk kegagalan operasi database Cloud Firestore.
class FirestoreException extends AppException {
  const FirestoreException(super.message, {super.code});

  factory FirestoreException.fromFirebaseCode(String code) {
    switch (code) {
      case 'permission-denied':
        return FirestoreException(
          'Anda tidak memiliki izin untuk melakukan aksi ini.',
          code: code,
        );
      case 'not-found':
        return FirestoreException(
          'Data yang diminta tidak ditemukan.',
          code: code,
        );
      case 'unavailable':
        return FirestoreException(
          'Layanan database sedang tidak tersedia. Periksa koneksi Anda.',
          code: code,
        );
      case 'failed-precondition':
        return FirestoreException(
          'Operasi gagal karena indeks atau prasyarat database belum siap.',
          code: code,
        );
      case 'already-exists':
        return FirestoreException(
          'Data sudah tersedia di database.',
          code: code,
        );
      case 'deadline-exceeded':
        return FirestoreException(
          'Waktu koneksi ke database habis. Silakan coba lagi.',
          code: code,
        );
      default:
        return FirestoreException(
          'Terjadi kesalahan pada penyimpanan data.',
          code: code,
        );
    }
  }
}

/// Exception ketika pengguna tidak memiliki hak akses (RBAC).
class PermissionDeniedException extends AppException {
  const PermissionDeniedException([
    super.message = 'Anda tidak memiliki hak akses untuk fitur ini.',
  ]) : super(code: 'rbac-denied');
}
