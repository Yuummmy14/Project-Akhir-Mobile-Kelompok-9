import 'package:flutter_test/flutter_test.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/core/enums/user_role.dart';
import 'package:unhaspace/core/exceptions/app_exception.dart';
import 'package:unhaspace/core/mixins/form_validator_mixin.dart';
import 'package:unhaspace/core/state/api_state.dart';
import 'package:unhaspace/models/user_model.dart';

class _TestFormValidator with FormValidatorMixin {}

void main() {
  late _TestFormValidator validator;

  setUp(() {
    validator = _TestFormValidator();
  });

  group('FormValidatorMixin', () {
    test('validateEmail menerima email valid dan menolak kosong/invalid', () {
      expect(validator.validateEmail('mahasiswa@unhas.ac.id'), isNull);
      expect(validator.validateEmail(''), isNotNull);
      expect(validator.validateEmail('   '), isNotNull);
      expect(validator.validateEmail('bukan-email'), isNotNull);
      expect(validator.validateEmail('user@domain'), isNotNull);
    });

    test('validatePassword memeriksa kosong dan panjang minimal 6 karakter', () {
      expect(validator.validatePassword('rahasia123'), isNull);
      expect(validator.validatePassword('123456'), isNull);
      expect(validator.validatePassword('12345'), isNotNull);
      expect(validator.validatePassword(''), isNotNull);
      expect(validator.validatePassword(null), isNotNull);
    });

    test('validateConfirmPassword mencocokkan password', () {
      expect(validator.validateConfirmPassword('abc123', 'abc123'), isNull);
      expect(validator.validateConfirmPassword('abc124', 'abc123'), isNotNull);
      expect(validator.validateConfirmPassword('', 'abc123'), isNotNull);
    });

    test('validateName, validateNim, dan validateProgramStudy', () {
      expect(validator.validateName('Andi Faiz'), isNull);
      expect(validator.validateName('AB'), isNotNull);
      expect(validator.validateName(''), isNotNull);

      expect(validator.validateNim('D121221001'), isNull);
      expect(validator.validateNim('123'), isNotNull);
      expect(validator.validateNim(''), isNotNull);

      expect(validator.validateProgramStudy('Teknik Informatika'), isNull);
      expect(validator.validateProgramStudy(''), isNotNull);
    });

    test('validatePostTitle, validatePostDescription, dan validateRequiredSelection', () {
      expect(validator.validatePostTitle('Perubahan Jadwal Kuliah'), isNull);
      expect(validator.validatePostTitle('Hai'), isNotNull);
      expect(validator.validatePostTitle(''), isNotNull);

      expect(
        validator.validatePostDescription('Kelas dipindahkan ke ruang PB-201.'),
        isNull,
      );
      expect(validator.validatePostDescription('Singkat'), isNotNull);
      expect(validator.validatePostDescription(''), isNotNull);

      expect(validator.validateRequiredSelection<String>('MK01'), isNull);
      expect(validator.validateRequiredSelection<String>(null), isNotNull);
      expect(validator.validateRequiredSelection<String>('  '), isNotNull);
    });
  });

  group('UserRole Enhanced Enum', () {
    test('fromString mengembalikan role yang tepat dengan fallback mahasiswa', () {
      expect(UserRole.fromString('mahasiswa'), UserRole.mahasiswa);
      expect(UserRole.fromString('admin'), UserRole.admin);
      expect(UserRole.fromString(' ADMIN '), UserRole.admin);
      expect(UserRole.fromString(null), UserRole.mahasiswa);
      expect(UserRole.fromString('unknown'), UserRole.mahasiswa);
    });

    test('properti RBAC dan canModifyPost bekerja sesuai ketentuan', () {
      expect(UserRole.mahasiswa.isMahasiswa, isTrue);
      expect(UserRole.mahasiswa.isAdmin, isFalse);
      expect(UserRole.mahasiswa.canManageCourses, isFalse);
      expect(UserRole.mahasiswa.canDeleteAnyPost, isFalse);

      expect(UserRole.admin.isAdmin, isTrue);
      expect(UserRole.admin.canManageCourses, isTrue);
      expect(UserRole.admin.canDeleteAnyPost, isTrue);

      // Mahasiswa hanya bisa memodifikasi post miliknya sendiri
      expect(
        UserRole.mahasiswa.canModifyPost(
          currentUid: 'user-1',
          postAuthorId: 'user-1',
        ),
        isTrue,
      );
      expect(
        UserRole.mahasiswa.canModifyPost(
          currentUid: 'user-1',
          postAuthorId: 'user-2',
        ),
        isFalse,
      );

      // Admin dapat memodifikasi/menghapus post siapa saja
      expect(
        UserRole.admin.canModifyPost(
          currentUid: 'admin-1',
          postAuthorId: 'user-2',
        ),
        isTrue,
      );
    });
  });

  group('ApiState<T>, AppException & UserModel', () {
    test('ApiState<T> mempertahankan state initial, loading, success, error', () {
      const initial = ApiState<String>.initial();
      expect(initial.isInitial, isTrue);
      expect(initial.hasData, isFalse);

      const loading = ApiState<String>.loading('cached');
      expect(loading.isLoading, isTrue);
      expect(loading.data, 'cached');

      const success = ApiState<String>.success('ok');
      expect(success.isSuccess, isTrue);
      expect(success.hasData, isTrue);
      expect(success.data, 'ok');

      const error = ApiState<String>.error('gagal');
      expect(error.hasError, isTrue);
      expect(error.errorMessage, 'gagal');
    });

    test('AuthFailureException memetakan kode Firebase Auth ke pesan ramah', () {
      final ex = AuthFailureException.fromFirebaseCode('wrong-password');
      expect(ex.code, 'wrong-password');
      expect(ex.message, contains('Kata sandi'));
    });

    test('UserModel.fromMap dan toMap konsisten dengan FirestoreConstants', () {
      final createdAt = DateTime(2026, 12, 1, 10, 0);
      final user = UserModel(
        uid: 'u-123',
        name: 'Budi Santoso',
        email: 'budi@unhas.ac.id',
        nim: 'D121221010',
        programStudy: 'Teknik Informatika',
        role: UserRole.admin,
        fcmToken: 'token-abc',
        enrolledCourseIds: const ['mk-mobile', 'mk-basdat'],
        createdAt: createdAt,
      );

      final map = user.toMap();
      expect(map[FirestoreConstants.fieldUid], 'u-123');
      expect(map[FirestoreConstants.fieldRole], 'admin');
      expect(
        map[FirestoreConstants.fieldEnrolledCourseIds],
        ['mk-mobile', 'mk-basdat'],
      );

      final parsed = UserModel.fromMap(map);
      expect(parsed.uid, user.uid);
      expect(parsed.name, user.name);
      expect(parsed.role, UserRole.admin);
      expect(parsed.fcmToken, 'token-abc');
      expect(parsed.enrolledCourseIds, ['mk-mobile', 'mk-basdat']);

      // Fallback aman bila dokumen lama belum punya field enrolledCourseIds
      final legacyMap = Map<String, dynamic>.from(map)
        ..remove(FirestoreConstants.fieldEnrolledCourseIds);
      final legacyUser = UserModel.fromMap(legacyMap);
      expect(legacyUser.enrolledCourseIds, isEmpty);
    });
  });
}
