/// Mixin validasi formulir untuk Login, Register, Create/Edit Post, dan Profile
/// (konsep Advance Dart: Mixins).
mixin FormValidatorMixin {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  String? validatePassword(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    if (raw.length < minLength) {
      return 'Kata sandi minimal $minLength karakter.';
    }
    return null;
  }

  String? validateConfirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi.';
    }
    if (raw != password) {
      return 'Konfirmasi kata sandi tidak cocok.';
    }
    return null;
  }

  String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama lengkap wajib diisi.';
    }
    if (trimmed.length < 3) {
      return 'Nama minimal 3 karakter.';
    }
    return null;
  }

  String? validateNim(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'NIM wajib diisi.';
    }
    if (trimmed.length < 5) {
      return 'NIM tidak valid.';
    }
    return null;
  }

  String? validateProgramStudy(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Program studi wajib diisi.';
    }
    return null;
  }

  String? validatePostTitle(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Judul informasi wajib diisi.';
    }
    if (trimmed.length < 4) {
      return 'Judul minimal 4 karakter.';
    }
    return null;
  }

  String? validatePostDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Deskripsi informasi wajib diisi.';
    }
    if (trimmed.length < 10) {
      return 'Deskripsi minimal 10 karakter.';
    }
    return null;
  }

  String? validateRequiredSelection<T>(
    T? value, {
    String fieldName = 'Pilihan',
  }) {
    if (value == null) {
      return '$fieldName wajib dipilih.';
    }
    if (value is String && value.trim().isEmpty) {
      return '$fieldName wajib dipilih.';
    }
    return null;
  }
}
