import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/exceptions/app_exception.dart';
import '../core/state/api_state.dart';
import '../models/bookmark_model.dart';
import '../models/post_model.dart';
import '../services/bookmark_service.dart';

typedef ScheduleDeadlineCallback = Future<void> Function({
  required String postId,
  required String title,
  required DateTime deadline,
});

typedef CancelReminderCallback = Future<void> Function(String postId);

/// Provider manajemen Saved/Bookmark per pengguna dan integrasi pengingat deadline (`FR-09`).
class BookmarkProvider extends ChangeNotifier {
  BookmarkProvider({
    BookmarkService? bookmarkService,
    this.onScheduleReminder,
    this.onCancelReminder,
  }) : _bookmarkService = bookmarkService ?? BookmarkService();

  final BookmarkService _bookmarkService;
  final ScheduleDeadlineCallback? onScheduleReminder;
  final CancelReminderCallback? onCancelReminder;

  ApiState<List<BookmarkModel>> _state = const ApiState.initial();
  StreamSubscription<List<BookmarkModel>>? _subscription;
  String? _activeUserId;
  String? _actionError;

  ApiState<List<BookmarkModel>> get state => _state;
  List<BookmarkModel> get bookmarks =>
      _state.data ?? const <BookmarkModel>[];
  String? get actionError => _actionError;

  /// Memeriksa apakah [postId] sudah disimpan oleh pengguna aktif.
  bool isBookmarked(String postId) {
    if (postId.isEmpty) return false;
    return bookmarks.any((item) => item.postId == postId);
  }

  /// Berlangganan stream bookmark milik [userId].
  void listenToBookmarks(String userId) {
    if (userId.isEmpty) {
      clear();
      return;
    }
    if (_activeUserId == userId && _subscription != null) return;

    _subscription?.cancel();
    _activeUserId = userId;
    _state = ApiState.loading(_state.data);
    notifyListeners();

    _subscription = _bookmarkService.streamUserBookmarks(userId).listen(
      (items) {
        _state = ApiState.success(items);
        notifyListeners();
      },
      onError: (Object error) {
        final message = error is AppException
            ? error.message
            : 'Gagal memuat daftar simpanan.';
        _state = ApiState.error(message, _state.data);
        notifyListeners();
      },
    );
  }

  /// Menambah atau menghapus bookmark, sekaligus menjadwalkan/membatalkan
  /// pengingat lokal deadline jika tersedia.
  Future<bool> toggleBookmark({
    required String userId,
    required PostModel post,
  }) async {
    if (userId.isEmpty) {
      _actionError = 'Silakan login terlebih dahulu.';
      notifyListeners();
      return false;
    }

    final currentlyBookmarked = isBookmarked(post.postId);
    _actionError = null;

    try {
      await _bookmarkService.toggleBookmark(
        userId: userId,
        postId: post.postId,
        isCurrentlyBookmarked: currentlyBookmarked,
      );

      if (currentlyBookmarked) {
        await onCancelReminder?.call(post.postId);
      } else if (post.deadline != null) {
        await onScheduleReminder?.call(
          postId: post.postId,
          title: post.title,
          deadline: post.deadline!,
        );
      }
      return true;
    } on AppException catch (e) {
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _actionError = 'Gagal memperbarui bookmark: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeBookmarkById({
    required String userId,
    required String postId,
  }) async {
    if (userId.isEmpty) return false;
    _actionError = null;

    try {
      await _bookmarkService.removeBookmark(userId: userId, postId: postId);
      await onCancelReminder?.call(postId);
      return true;
    } on AppException catch (e) {
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _actionError = 'Gagal menghapus bookmark: $e';
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _activeUserId = null;
    _state = const ApiState.initial();
    _actionError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
