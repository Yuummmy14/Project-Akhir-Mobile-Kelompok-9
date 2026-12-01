import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/enums/post_category.dart';
import '../core/exceptions/app_exception.dart';
import '../core/state/api_state.dart';
import '../models/post_model.dart';
import '../services/post_service.dart';

/// Provider manajemen publikasi *real-time*, filter kategori/mata kuliah,
/// pencarian, dan operasi CRUD (konsep Advance Dart: `Stream` & `ApiState<T>`).
class PostProvider extends ChangeNotifier {
  PostProvider({PostService? postService})
      : _postService = postService ?? PostService();

  final PostService _postService;

  ApiState<List<PostModel>> _state = const ApiState.initial();
  StreamSubscription<List<PostModel>>? _subscription;

  PostCategory? _selectedCategory;
  String? _selectedCourseId;
  String _searchQuery = '';

  bool _isSubmitting = false;
  String? _actionError;

  ApiState<List<PostModel>> get state => _state;
  List<PostModel> get allPosts => _state.data ?? const <PostModel>[];
  PostCategory? get selectedCategory => _selectedCategory;
  String? get selectedCourseId => _selectedCourseId;
  String get searchQuery => _searchQuery;
  bool get isSubmitting => _isSubmitting;
  String? get actionError => _actionError;

  /// Daftar publikasi setelah disaring berdasarkan kategori, mata kuliah,
  /// dan kata kunci judul.
  List<PostModel> get filteredPosts {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    return allPosts.where((post) {
      if (_selectedCategory != null && post.category != _selectedCategory) {
        return false;
      }
      if (_selectedCourseId != null &&
          _selectedCourseId!.isNotEmpty &&
          post.courseId != _selectedCourseId) {
        return false;
      }
      if (normalizedQuery.isNotEmpty &&
          !post.title.toLowerCase().contains(normalizedQuery)) {
        return false;
      }
      return true;
    }).toList();
  }

  /// Mengambil riwayat publikasi milik pengguna tertentu (dipakai di `ProfileScreen`).
  List<PostModel> postsByUser(String uid) {
    if (uid.isEmpty) return const <PostModel>[];
    return allPosts.where((post) => post.authorId == uid).toList();
  }

  /// Mengambil daftar publikasi untuk mata kuliah tertentu (dipakai di `CoursesScreen`).
  List<PostModel> postsByCourse(String courseId) {
    if (courseId.isEmpty) return const <PostModel>[];
    return allPosts.where((post) => post.courseId == courseId).toList();
  }

  /// Mencari publikasi berdasarkan [postId] dari cache stream aktif.
  PostModel? getPostById(String postId) {
    for (final post in allPosts) {
      if (post.postId == postId) return post;
    }
    return null;
  }

  /// Berlangganan stream Firestore `posts` secara *real-time*.
  void listenToPosts() {
    if (_subscription != null) return;

    _state = ApiState.loading(_state.data);
    notifyListeners();

    _subscription = _postService.streamPosts().listen(
      (posts) {
        _state = ApiState.success(posts);
        notifyListeners();
      },
      onError: (Object error) {
        final message = error is AppException
            ? error.message
            : 'Gagal memuat daftar informasi.';
        _state = ApiState.error(message, _state.data);
        notifyListeners();
      },
    );
  }

  /// Memulai ulang langganan stream (mis. saat *pull-to-refresh*).
  Future<void> refreshPosts() async {
    await _subscription?.cancel();
    _subscription = null;
    listenToPosts();
  }

  void setCategoryFilter(PostCategory? category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    notifyListeners();
  }

  void setCourseFilter(String? courseId) {
    if (_selectedCourseId == courseId) return;
    _selectedCourseId = courseId;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _selectedCategory = null;
    _selectedCourseId = null;
    _searchQuery = '';
    notifyListeners();
  }

  Future<bool> createPost(PostModel post) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _postService.createPost(post);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal membuat publikasi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePost(PostModel post) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _postService.updatePost(post);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal memperbarui publikasi: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePost(String postId) async {
    _isSubmitting = true;
    _actionError = null;
    notifyListeners();

    try {
      await _postService.deletePost(postId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on AppException catch (e) {
      _isSubmitting = false;
      _actionError = e.message;
      notifyListeners();
      return false;
    } catch (e) {
      _isSubmitting = false;
      _actionError = 'Gagal menghapus publikasi: $e';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
