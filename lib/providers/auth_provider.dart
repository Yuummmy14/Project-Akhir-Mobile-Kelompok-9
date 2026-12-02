import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../core/enums/user_role.dart';
import '../core/exceptions/app_exception.dart';
import '../core/state/api_state.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

typedef FcmTokenFetcher = Future<String?> Function();

/// Provider autentikasi, sesi aktif, RBAC, dan profil pengguna.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    UserService? userService,
    FcmTokenFetcher? fcmTokenFetcher,
  })  : _authService = authService ?? AuthService(),
        _userService = userService ?? UserService(),
        _fcmTokenFetcher = fcmTokenFetcher ?? _defaultFcmTokenFetcher;

  final AuthService _authService;
  final UserService _userService;
  final FcmTokenFetcher _fcmTokenFetcher;

  ApiState<UserModel?> _state = const ApiState.initial();

  ApiState<UserModel?> get state => _state;
  UserModel? get currentUser => _state.data;
  bool get isAuthenticated => _state.data != null;
  bool get isAdmin => _state.data?.role == UserRole.admin;
  String? get currentUid => _state.data?.uid;
  List<String> get enrolledCourseIds =>
      _state.data?.enrolledCourseIds ?? const <String>[];
  bool isEnrolledInCourse(String courseId) =>
      enrolledCourseIds.contains(courseId);
  bool get isLoading => _state.isLoading;
  String? get errorMessage => _state.errorMessage;

  static Future<String?> _defaultFcmTokenFetcher() async {
    try {
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  Future<UserModel> _syncFcmToken(UserModel user) async {
    try {
      final token = await _fcmTokenFetcher();
      if (token != null && token.isNotEmpty && token != user.fcmToken) {
        await _userService.updateFcmToken(user.uid, token);
        return user.copyWith(fcmToken: token);
      }
    } catch (_) {
      // Kegagalan sinkronisasi token FCM tidak boleh menggagalkan login.
    }
    return user;
  }

  /// Memeriksa sesi Firebase Auth saat aplikasi dibuka (SplashScreen).
  Future<bool> checkAuthStatus() async {
    _state = ApiState.loading(_state.data);
    notifyListeners();

    try {
      final firebaseUser = _authService.currentUser;
      if (firebaseUser == null) {
        _state = const ApiState.success(null);
        notifyListeners();
        return false;
      }

      final profile = await _userService.getUserById(firebaseUser.uid);
      if (profile == null) {
        await _authService.logout();
        _state = const ApiState.success(null);
        notifyListeners();
        return false;
      }

      final syncedUser = await _syncFcmToken(profile);
      _state = ApiState.success(syncedUser);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _state = ApiState.error(e.message);
      notifyListeners();
      return false;
    } catch (e) {
      _state = ApiState.error('Gagal memeriksa sesi pengguna: $e');
      notifyListeners();
      return false;
    }
  }

  /// Mendaftarkan pengguna baru dengan peran awal `mahasiswa`.
  Future<bool> register({
    required String name,
    required String nim,
    required String programStudy,
    required String email,
    required String password,
  }) async {
    _state = ApiState.loading(_state.data);
    notifyListeners();

    try {
      final credential = await _authService.registerWithEmail(
        email: email,
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        throw const AuthFailureException('UID pengguna tidak ditemukan.');
      }

      final token = await _fcmTokenFetcher();
      final newUser = UserModel(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        nim: nim.trim(),
        programStudy: programStudy.trim(),
        role: UserRole.mahasiswa,
        fcmToken: token,
        createdAt: DateTime.now(),
      );

      await _userService.createUser(newUser);
      _state = ApiState.success(newUser);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _state = ApiState.error(e.message);
      notifyListeners();
      return false;
    } catch (e) {
      _state = ApiState.error('Registrasi gagal: $e');
      notifyListeners();
      return false;
    }
  }

  /// Masuk ke aplikasi menggunakan email dan password.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _state = ApiState.loading(_state.data);
    notifyListeners();

    try {
      final credential = await _authService.loginWithEmail(
        email: email,
        password: password,
      );
      final uid = credential.user?.uid;
      if (uid == null || uid.isEmpty) {
        throw const AuthFailureException('UID pengguna tidak ditemukan.');
      }

      final profile = await _userService.getUserById(uid);
      if (profile == null) {
        throw const FirestoreException(
          'Profil pengguna belum terdaftar di database.',
          code: 'not-found',
        );
      }

      final syncedUser = await _syncFcmToken(profile);
      _state = ApiState.success(syncedUser);
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _state = ApiState.error(e.message);
      notifyListeners();
      return false;
    } catch (e) {
      _state = ApiState.error('Gagal masuk: $e');
      notifyListeners();
      return false;
    }
  }

  /// Memperbarui nama tampilan pengguna aktif.
  Future<bool> updateDisplayName(String newName) async {
    final user = _state.data;
    if (user == null) {
      _state = const ApiState.error('Pengguna belum login.');
      notifyListeners();
      return false;
    }

    _state = ApiState.loading(user);
    notifyListeners();

    try {
      final trimmed = newName.trim();
      await _userService.updateUserName(user.uid, trimmed);
      _state = ApiState.success(user.copyWith(name: trimmed));
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _state = ApiState.error(e.message, user);
      notifyListeners();
      return false;
    } catch (e) {
      _state = ApiState.error('Gagal memperbarui nama tampilan: $e', user);
      notifyListeners();
      return false;
    }
  }

  /// Menambah atau melepas mata kuliah dari daftar "Mata Kuliah Saya".
  Future<bool> toggleEnrolledCourse(String courseId) async {
    final user = _state.data;
    if (user == null || courseId.isEmpty) {
      return false;
    }

    final updated = List<String>.from(user.enrolledCourseIds);
    if (updated.contains(courseId)) {
      updated.remove(courseId);
    } else {
      updated.add(courseId);
    }

    try {
      await _userService.updateEnrolledCourses(user.uid, updated);
      _state = ApiState.success(user.copyWith(enrolledCourseIds: updated));
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _state = ApiState.error(e.message, user);
      notifyListeners();
      return false;
    } catch (e) {
      _state = ApiState.error('Gagal memperbarui mata kuliah: $e', user);
      notifyListeners();
      return false;
    }
  }

  /// Keluar dari akun dan mereset state sesi.
  Future<void> logout() async {
    _state = ApiState.loading(_state.data);
    notifyListeners();

    try {
      await _authService.logout();
      _state = const ApiState.initial();
      notifyListeners();
    } on AppException catch (e) {
      _state = ApiState.error(e.message, _state.data);
      notifyListeners();
    } catch (e) {
      _state = ApiState.error('Gagal logout: $e', _state.data);
      notifyListeners();
    }
  }

  void clearError() {
    if (_state.hasError) {
      _state = _state.data != null
          ? ApiState.success(_state.data)
          : const ApiState.initial();
      notifyListeners();
    }
  }
}
