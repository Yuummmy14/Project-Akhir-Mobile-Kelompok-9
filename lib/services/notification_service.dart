import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants/firestore_constants.dart';
import '../firebase_options.dart';

/// Top-level handler untuk menangani pesan FCM saat aplikasi di background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Gagal inisialisasi Firebase di background handler: $e');
  }
  debugPrint('FCM background message diterima: ${message.messageId}');
}

typedef TopicSubscriptionCallback = Future<void> Function(String topic);
typedef ScheduleLocalNotificationCallback = Future<void> Function({
  required int id,
  required String title,
  required String body,
  required DateTime scheduledAt,
  String? payload,
});
typedef CancelLocalNotificationCallback = Future<void> Function(int id);
typedef CancelAllLocalNotificationsCallback = Future<void> Function();

/// Layanan Push Notifications (FCM) dan pengingat lokal (`flutter_local_notifications`)
/// untuk aplikasi UNHASPACE (`FR-12`).
class NotificationService {
  NotificationService._internal()
      : _isTestable = false,
        _onSubscribeTopic = null,
        _onUnsubscribeTopic = null,
        _onScheduleLocal = null,
        _onCancelLocal = null,
        _onCancelAllLocal = null,
        _nowProvider = DateTime.now;

  /// Constructor khusus untuk unit/widget testing tanpa ketergantungan platform channel.
  @visibleForTesting
  NotificationService.testable({
    TopicSubscriptionCallback? onSubscribeTopic,
    TopicSubscriptionCallback? onUnsubscribeTopic,
    ScheduleLocalNotificationCallback? onScheduleLocal,
    CancelLocalNotificationCallback? onCancelLocal,
    CancelAllLocalNotificationsCallback? onCancelAllLocal,
    DateTime Function()? nowProvider,
    bool initialEnabled = true,
  })  : _isTestable = true,
        _onSubscribeTopic = onSubscribeTopic, // ignore: prefer_initializing_formals
        _onUnsubscribeTopic = onUnsubscribeTopic, // ignore: prefer_initializing_formals
        _onScheduleLocal = onScheduleLocal, // ignore: prefer_initializing_formals
        _onCancelLocal = onCancelLocal, // ignore: prefer_initializing_formals
        _onCancelAllLocal = onCancelAllLocal, // ignore: prefer_initializing_formals
        _nowProvider = nowProvider ?? DateTime.now,
        _notificationsEnabled = initialEnabled;

  static final NotificationService instance = NotificationService._internal();

  factory NotificationService() => instance;

  final bool _isTestable;
  final TopicSubscriptionCallback? _onSubscribeTopic;
  final TopicSubscriptionCallback? _onUnsubscribeTopic;
  final ScheduleLocalNotificationCallback? _onScheduleLocal;
  final CancelLocalNotificationCallback? _onCancelLocal;
  final CancelAllLocalNotificationsCallback? _onCancelAllLocal;
  final DateTime Function() _nowProvider;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _notificationsEnabled = true;

  bool get notificationsEnabled => _notificationsEnabled;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    FirestoreConstants.notificationChannelId,
    'Notifikasi UNHASPACE',
    description:
        'Notifikasi informasi perkuliahan terbaru dan pengingat tenggat tugas.',
    importance: Importance.high,
  );

  /// Menghasilkan ID integer non-negatif deterministik dari [postId].
  static int notificationIdForPost(String postId) =>
      postId.hashCode & 0x7fffffff;

  /// Menentukan waktu pengingat terbaik sebelum [deadline]:
  /// - Prioritas 1: H-1 (24 jam sebelum tenggat) jika masih di masa depan.
  /// - Prioritas 2: H-2 jam sebelum tenggat jika masih di masa depan.
  /// - Prioritas 3: Tepat pada [deadline] jika masih > 1 menit dari [now].
  /// - Mengembalikan `null` jika [deadline] sudah lewat.
  static DateTime? computeReminderTime({
    required DateTime deadline,
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    if (!deadline.isAfter(reference.add(const Duration(minutes: 1)))) {
      return null;
    }

    final oneDayBefore = deadline.subtract(const Duration(hours: 24));
    if (oneDayBefore.isAfter(reference.add(const Duration(minutes: 1)))) {
      return oneDayBefore;
    }

    final twoHoursBefore = deadline.subtract(const Duration(hours: 2));
    if (twoHoursBefore.isAfter(reference.add(const Duration(minutes: 1)))) {
      return twoHoursBefore;
    }

    return deadline;
  }

  /// Menginisialisasi `timezone`, `flutter_local_notifications`, izin Android 13+,
  /// dan listener `FirebaseMessaging` (*foreground* & tap).
  Future<void> init({
    void Function(RemoteMessage message)? onNotificationOpened,
  }) async {
    if (_isTestable || _initialized) return;

    try {
      tz_data.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _localNotifications.initialize(settings: initSettings);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_androidChannel);
      await androidPlugin?.requestNotificationsPermission();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (!kIsWeb && _notificationsEnabled) {
        await messaging.subscribeToTopic(
          FirestoreConstants.fcmTopicAllStudents,
        );
      }

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (!_notificationsEnabled) return;
        final notification = message.notification;
        final title = notification?.title ??
            (message.data['title'] as String?) ??
            'Informasi Baru UNHASPACE';
        final body = notification?.body ??
            (message.data['body'] as String?) ??
            'Ada pembaruan informasi perkuliahan.';

        showLocalNotification(
          id: message.hashCode & 0x7fffffff,
          title: title,
          body: body,
          payload: message.data['postId'] as String?,
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onNotificationOpened?.call(message);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        onNotificationOpened?.call(initialMessage);
      }

      _initialized = true;
    } catch (e) {
      debugPrint('Inisialisasi NotificationService dilewati/gagal: $e');
    }
  }

  NotificationDetails _buildNotificationDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _androidChannel.id,
        _androidChannel.name,
        channelDescription: _androidChannel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  /// Menampilkan notifikasi lokal secara langsung (mis. saat pesan FCM masuk di *foreground*).
  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (_isTestable) return;
    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _buildNotificationDetails(),
        payload: payload,
      );
    } catch (e) {
      debugPrint('Gagal menampilkan notifikasi lokal: $e');
    }
  }

  /// Menjadwalkan pengingat lokal ketika pengguna menyimpan publikasi dengan tenggat waktu.
  Future<bool> scheduleDeadlineReminder({
    required String postId,
    required String title,
    required DateTime deadline,
  }) async {
    if (!_notificationsEnabled) return false;

    final scheduledAt = computeReminderTime(
      deadline: deadline,
      now: _nowProvider(),
    );
    if (scheduledAt == null) return false;

    final id = notificationIdForPost(postId);
    final reminderBody =
        'Pengingat tenggat untuk "$title". Segera cek detailnya di UNHASPACE.';

    if (_isTestable) {
      await _onScheduleLocal?.call(
        id: id,
        title: 'Pengingat Tenggat Tugas',
        body: reminderBody,
        scheduledAt: scheduledAt,
        payload: postId,
      );
      return true;
    }

    try {
      await _localNotifications.zonedSchedule(
        id: id,
        title: 'Pengingat Tenggat Tugas',
        body: reminderBody,
        scheduledDate: tz.TZDateTime.from(scheduledAt, tz.local),
        notificationDetails: _buildNotificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: postId,
      );
      return true;
    } catch (e) {
      debugPrint('Gagal menjadwalkan pengingat deadline: $e');
      return false;
    }
  }

  /// Membatalkan pengingat lokal untuk [postId] ketika bookmark dihapus.
  Future<void> cancelReminder(String postId) async {
    final id = notificationIdForPost(postId);
    if (_isTestable) {
      await _onCancelLocal?.call(id);
      return;
    }

    try {
      await _localNotifications.cancel(id: id);
    } catch (e) {
      debugPrint('Gagal membatalkan pengingat: $e');
    }
  }

  /// Mengaktifkan atau menonaktifkan langganan notifikasi topik `all_students`.
  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;

    if (_isTestable) {
      if (enabled) {
        await _onSubscribeTopic?.call(FirestoreConstants.fcmTopicAllStudents);
      } else {
        await _onUnsubscribeTopic?.call(FirestoreConstants.fcmTopicAllStudents);
        await _onCancelAllLocal?.call();
      }
      return;
    }

    try {
      if (!kIsWeb) {
        final messaging = FirebaseMessaging.instance;
        if (enabled) {
          await messaging.subscribeToTopic(
            FirestoreConstants.fcmTopicAllStudents,
          );
        } else {
          await messaging.unsubscribeFromTopic(
            FirestoreConstants.fcmTopicAllStudents,
          );
        }
      }
      if (!enabled) {
        await _localNotifications.cancelAll();
      }
    } catch (e) {
      debugPrint('Gagal mengubah pengaturan notifikasi: $e');
    }
  }
}
