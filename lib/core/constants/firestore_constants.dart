/// Konstanta nama koleksi, field Cloud Firestore, role, dan topik FCM.
abstract final class FirestoreConstants {
  // Nama Koleksi
  static const String usersCollection = 'users';
  static const String coursesCollection = 'courses';
  static const String postsCollection = 'posts';
  static const String bookmarksCollection = 'bookmarks';

  // Field Koleksi users
  static const String fieldUid = 'uid';
  static const String fieldName = 'name';
  static const String fieldEmail = 'email';
  static const String fieldNim = 'nim';
  static const String fieldProgramStudy = 'programStudy';
  static const String fieldRole = 'role';
  static const String fieldFcmToken = 'fcmToken';
  static const String fieldEnrolledCourseIds = 'enrolledCourseIds';
  static const String fieldCreatedAt = 'createdAt';

  // Field Koleksi courses
  static const String fieldCourseId = 'courseId';
  static const String fieldCourseName = 'courseName';
  static const String fieldCourseCode = 'courseCode';

  // Field Koleksi posts
  static const String fieldPostId = 'postId';
  static const String fieldTitle = 'title';
  static const String fieldDescription = 'description';
  static const String fieldCategory = 'category';
  static const String fieldAuthorId = 'authorId';
  static const String fieldAuthorName = 'authorName';
  static const String fieldDeadline = 'deadline';
  static const String fieldUpdatedAt = 'updatedAt';

  // Field Koleksi bookmarks (fieldPostId menggunakan konstanta dari posts)
  static const String fieldBookmarkId = 'bookmarkId';
  static const String fieldUserId = 'userId';
  static const String fieldSavedAt = 'savedAt';

  // Nilai Role RBAC
  static const String roleMahasiswa = 'mahasiswa';
  static const String roleAdmin = 'admin';

  // Konfigurasi Push Notification
  static const String fcmTopicAllStudents = 'all_students';
  static const String notificationChannelId = 'unhaspace_channel';
}
