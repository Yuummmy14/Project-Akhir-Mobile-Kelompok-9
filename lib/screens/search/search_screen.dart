import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums/post_category.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bookmark_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../post/detail_post_screen.dart';

/// Fungsi murni untuk menyaring daftar publikasi menggunakan Higher-Order Functions
/// (`where`, `toList`) tanpa memutasi list asli (`FR-07`, `FR-08`).
List<PostModel> filterPosts({
  required List<PostModel> posts,
  String query = '',
  PostCategory? category,
  String? courseId,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return posts.where((post) {
    if (category != null && post.category != category) {
      return false;
    }
    if (courseId != null && courseId.isNotEmpty && post.courseId != courseId) {
      return false;
    }
    if (normalizedQuery.isNotEmpty &&
        !post.title.toLowerCase().contains(normalizedQuery)) {
      return false;
    }
    return true;
  }).toList();
}

/// Halaman Pencarian & Filter Informasi (`FR-07`, `FR-08`).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  PostCategory? _selectedCategory;
  String? _selectedCourseId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final postProvider = context.read<PostProvider>();
      if (postProvider.state.isInitial) {
        postProvider.listenToPosts();
      }
      final courseProvider = context.read<CourseProvider>();
      if (courseProvider.state.isInitial) {
        courseProvider.listenToCourses();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
      _selectedCourseId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final bookmarkProvider = context.watch<BookmarkProvider>();

    final courses = courseProvider.courses;
    final courseOptions = courseProvider.courseOptionsMap;
    final results = filterPosts(
      posts: postProvider.allPosts,
      query: _query,
      category: _selectedCategory,
      courseId: _selectedCourseId,
    );

    final hasActiveFilter = _query.trim().isNotEmpty ||
        _selectedCategory != null ||
        (_selectedCourseId != null && _selectedCourseId!.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Informasi'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              key: const Key('search_query_field'),
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _query = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Cari judul pengumuman, tugas, atau materi...',
                prefixIcon: const Icon(Icons.search_rounded),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: Color(0xFFEFE9E2)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(
                    color: Color(0xFF801D35),
                    width: 1.5,
                  ),
                ),
                suffixIcon: hasActiveFilter
                    ? IconButton(
                        key: const Key('search_clear_button'),
                        tooltip: 'Bersihkan pencarian',
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear_rounded),
                      )
                    : null,
              ),
            ),
          ),
          CategoryFilterBar(
            selectedCategory: _selectedCategory,
            onSelected: (category) {
              setState(() {
                _selectedCategory = category;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: DropdownButtonFormField<String?>(
              key: const Key('search_course_dropdown'),
              initialValue: _selectedCourseId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Filter Mata Kuliah',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua Mata Kuliah'),
                ),
                ...courses.map(
                  (course) => DropdownMenuItem<String?>(
                    value: course.courseId,
                    child: Text(
                      course.displayLabel,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCourseId = value;
                });
              },
            ),
          ),
          Expanded(
            child: postProvider.state.isLoading && !postProvider.state.hasData
                ? const LoadingWidget(message: 'Memuat data informasi...')
                : results.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.search_off_rounded,
                        title: 'Informasi Tidak Ditemukan',
                        subtitle: hasActiveFilter
                            ? 'Coba ubah kata kunci atau filter kategori/mata kuliah.'
                            : 'Belum ada informasi perkuliahan tersedia.',
                        action: hasActiveFilter
                            ? SizedBox(
                                width: 180,
                                child: OutlinedButton(
                                  onPressed: _clearSearch,
                                  child: const Text('Reset Filter'),
                                ),
                              )
                            : null,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final post = results[index];
                          final isBookmarked =
                              bookmarkProvider.isBookmarked(post.postId);

                          Future<void> toggleBookmark() async {
                            final uid = authProvider.currentUid ?? '';
                            await bookmarkProvider.toggleBookmark(
                              userId: uid,
                              post: post,
                            );
                          }

                          return PostCard(
                            post: post,
                            courseName:
                                courseProvider.getCourseNameById(post.courseId),
                            isBookmarked: isBookmarked,
                            onBookmarkTap: toggleBookmark,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DetailPostScreen(
                                    post: post,
                                    courseName: courseProvider
                                        .getCourseNameById(post.courseId),
                                    courseOptions: courseOptions.isEmpty
                                        ? null
                                        : courseOptions,
                                    isBookmarked: isBookmarked,
                                    onBookmarkTap: toggleBookmark,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
