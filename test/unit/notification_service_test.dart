import 'package:flutter_test/flutter_test.dart';

import 'package:unhaspace/core/constants/firestore_constants.dart';
import 'package:unhaspace/services/notification_service.dart';

void main() {
  group('NotificationService Helpers', () {
    test('notificationIdForPost menghasilkan integer non-negatif deterministik',
        () {
      final id1 = NotificationService.notificationIdForPost('post-abc-123');
      final id2 = NotificationService.notificationIdForPost('post-abc-123');
      final idOther = NotificationService.notificationIdForPost('post-xyz-999');

      expect(id1, greaterThanOrEqualTo(0));
      expect(id1, id2);
      expect(id1, isNot(idOther));
    });

    test('computeReminderTime memilih H-1, fallback H-2 jam, atau null jika lewat',
        () {
      final now = DateTime(2026, 12, 1, 10, 0);

      // Tenggat 3 hari lagi -> pengingat H-1 (24 jam sebelumnya)
      final threeDaysLater = DateTime(2026, 12, 4, 10, 0);
      expect(
        NotificationService.computeReminderTime(
          deadline: threeDaysLater,
          now: now,
        ),
        DateTime(2026, 12, 3, 10, 0),
      );

      // Tenggat 6 jam lagi -> fallback H-2 jam
      final sixHoursLater = DateTime(2026, 12, 1, 16, 0);
      expect(
        NotificationService.computeReminderTime(
          deadline: sixHoursLater,
          now: now,
        ),
        DateTime(2026, 12, 1, 14, 0),
      );

      // Tenggat 30 menit lagi -> tepat pada waktu tenggat
      final thirtyMinutesLater = DateTime(2026, 12, 1, 10, 30);
      expect(
        NotificationService.computeReminderTime(
          deadline: thirtyMinutesLater,
          now: now,
        ),
        thirtyMinutesLater,
      );

      // Tenggat sudah lewat -> null
      final pastDeadline = DateTime(2026, 12, 1, 9, 0);
      expect(
        NotificationService.computeReminderTime(
          deadline: pastDeadline,
          now: now,
        ),
        isNull,
      );
    });
  });

  group('NotificationService Actions (Testable)', () {
    test('scheduleDeadlineReminder dan cancelReminder memanggil callback lokal',
        () async {
      int? scheduledId;
      DateTime? capturedScheduledAt;
      int? cancelledId;

      final service = NotificationService.testable(
        nowProvider: () => DateTime(2026, 12, 1, 10, 0),
        onScheduleLocal: ({
          required int id,
          required String title,
          required String body,
          required DateTime scheduledAt,
          String? payload,
        }) async {
          scheduledId = id;
          capturedScheduledAt = scheduledAt;
        },
        onCancelLocal: (id) async {
          cancelledId = id;
        },
      );

      final scheduled = await service.scheduleDeadlineReminder(
        postId: 'post-1',
        title: 'Tugas Mobile',
        deadline: DateTime(2026, 12, 5, 10, 0),
      );

      expect(scheduled, isTrue);
      expect(scheduledId, NotificationService.notificationIdForPost('post-1'));
      expect(capturedScheduledAt, DateTime(2026, 12, 4, 10, 0));

      await service.cancelReminder('post-1');
      expect(cancelledId, scheduledId);
    });

    test('setNotificationsEnabled mengelola subscribe/unsubscribe topik all_students',
        () async {
      final subscribedTopics = <String>[];
      final unsubscribedTopics = <String>[];
      var cancelAllCalled = false;

      final service = NotificationService.testable(
        onSubscribeTopic: (topic) async => subscribedTopics.add(topic),
        onUnsubscribeTopic: (topic) async => unsubscribedTopics.add(topic),
        onCancelAllLocal: () async => cancelAllCalled = true,
      );

      expect(service.notificationsEnabled, isTrue);

      await service.setNotificationsEnabled(false);
      expect(service.notificationsEnabled, isFalse);
      expect(unsubscribedTopics, [FirestoreConstants.fcmTopicAllStudents]);
      expect(cancelAllCalled, isTrue);

      await service.setNotificationsEnabled(true);
      expect(service.notificationsEnabled, isTrue);
      expect(subscribedTopics, [FirestoreConstants.fcmTopicAllStudents]);
    });
  });
}
