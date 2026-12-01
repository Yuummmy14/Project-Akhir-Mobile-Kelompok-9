import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_constants.dart';
import '../core/enums/user_role.dart';

/// Model data pengguna UNHASPACE sesuai skema koleksi `users` pada PRD v1.1.
class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.nim,
    required this.programStudy,
    required this.role,
    this.fcmToken,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String nim;
  final String programStudy;
  final UserRole role;
  final String? fcmToken;
  final DateTime createdAt;

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return UserModel.fromMap(data, id: doc.id);
  }

  factory UserModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final rawCreatedAt = map[FirestoreConstants.fieldCreatedAt];
    DateTime parsedCreatedAt;
    if (rawCreatedAt is Timestamp) {
      parsedCreatedAt = rawCreatedAt.toDate();
    } else if (rawCreatedAt is DateTime) {
      parsedCreatedAt = rawCreatedAt;
    } else if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt) ?? DateTime.now();
    } else {
      parsedCreatedAt = DateTime.now();
    }

    return UserModel(
      uid: (map[FirestoreConstants.fieldUid] as String?) ?? id ?? '',
      name: (map[FirestoreConstants.fieldName] as String?) ?? '',
      email: (map[FirestoreConstants.fieldEmail] as String?) ?? '',
      nim: (map[FirestoreConstants.fieldNim] as String?) ?? '',
      programStudy:
          (map[FirestoreConstants.fieldProgramStudy] as String?) ?? '',
      role: UserRole.fromString(map[FirestoreConstants.fieldRole] as String?),
      fcmToken: map[FirestoreConstants.fieldFcmToken] as String?,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      FirestoreConstants.fieldUid: uid,
      FirestoreConstants.fieldName: name,
      FirestoreConstants.fieldEmail: email,
      FirestoreConstants.fieldNim: nim,
      FirestoreConstants.fieldProgramStudy: programStudy,
      FirestoreConstants.fieldRole: role.firestoreValue,
      FirestoreConstants.fieldFcmToken: fcmToken,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? nim,
    String? programStudy,
    UserRole? role,
    String? fcmToken,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      nim: nim ?? this.nim,
      programStudy: programStudy ?? this.programStudy,
      role: role ?? this.role,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.uid == uid &&
        other.name == name &&
        other.email == email &&
        other.nim == nim &&
        other.programStudy == programStudy &&
        other.role == role &&
        other.fcmToken == fcmToken &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        uid,
        name,
        email,
        nim,
        programStudy,
        role,
        fcmToken,
        createdAt,
      );

  @override
  String toString() =>
      'UserModel(uid: $uid, name: $name, nim: $nim, role: ${role.firestoreValue})';
}
