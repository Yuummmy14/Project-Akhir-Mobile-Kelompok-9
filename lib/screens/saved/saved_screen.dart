import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums/post_category.dart';
import '../../core/theme/app_theme.dart';
import '../../models/bookmark_model.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bookmark_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../../widgets/unhaspace_header.dart';
import '../post/detail_post_screen.dart';

/// Halaman daftar publikasi yang disimpan (Bookmark) oleh pengguna (`FR-09`).
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  PostCategory? _selectedCategory;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthProvider>().currentUid ?? '';
      if (uid.isNotEmpty) {
        context.read<BookmarkProvider>().listenToBookmarks(uid);
      }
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
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final bookmarkProvider = context.watch<BookmarkProvider>();
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();

    final uid = authProvider.currentUid ?? '';
    final state = bookmarkProvider.state;
    final bookmarks = bookmarkProvider.bookmarks;

    final resolvedItems = bookmarks
        .map(
          (bookmark) => (
            bookmark: bookmark,
            post: postProvider.getPostById(bookmark.postId),
          ),
        )
        .toList();

    final filteredItems = _selectedCategory == null
        ? resolvedItems
        : resolvedItems
            .where((entry) => entry.post?.category == _selectedCategory)
            .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const UnhaspaceHeader(sectionLabel: 'Tersimpan'),
            Expanded(
              child: state.isLoading && !state.hasData
                  ? const LoadingWidget(message: 'Memuat informasi tersimpan...')
                  : state.hasError && !state.hasData
                      ? ErrorStateWidget(
                          message: state.errorMessage ?? 'Gagal memuat bookmark.',
                          onRetry: uid.isNotEmpty
                              ? () => bookmarkProvider.listenToBookmarks(uid)
                              : null,
                        )
                      : resolvedItems.isEmpty
                          ? const EmptyStateWidget(
                              icon: Icons.bookmark_border_rounded,
                              title: 'Belum Ada Informasi Tersimpan',
                              subtitle:
                                  'Ketuk ikon bookmark pada informasi penting agar mudah diakses kembali di sini.',
                            )
                          : ListView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 110),
                              children: [
                                SizedBox(
                                  height: 40,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      _SavedFilterPill(
                                        label: 'Semua (${resolvedItems.length})',
                                        isSelected: _selectedCategory == null,
                                        onTap: () => setState(
                                          () => _selectedCategory = null,
                                        ),
                                      ),
                                      for (final category
                                          in PostCategory.values) ...[
                                        if (resolvedItems.any(
                                          (e) => e.post?.category == category,
                                        )) ...[
                                          const SizedBox(width: 8),
                                          _SavedFilterPill(
                                            label:
                                                '${category.label} (${resolvedItems.where((e) => e.post?.category == category).length})',
                                            isSelected:
                                                _selectedCategory == category,
                                            onTap: () => setState(
                                              () => _selectedCategory =
                                                  _selectedCategory == category
                                                      ? null
                                                      : category,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                for (var i = 0; i < filteredItems.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 12),
                                  Builder(
                                    builder: (context) {
                                      final entry = filteredItems[i];
                                      final BookmarkModel bookmark =
                                          entry.bookmark;
                                      final PostModel? post = entry.post;

                                      if (post == null) {
                                        return _DeletedPostBookmarkCard(
                                          key: Key(
                                            'deleted_bookmark_${bookmark.postId}',
                                          ),
                                          onRemove: () async {
                                            await bookmarkProvider
                                                .removeBookmarkById(
                                              userId: uid,
                                              postId: bookmark.postId,
                                            );
                                          },
                                        );
                                      }

                                      Future<void> toggleBookmark() async {
                                        await bookmarkProvider.toggleBookmark(
                                          userId: uid,
                                          post: post,
                                        );
                                      }

                                      final courseName = courseProvider
                                          .getCourseNameById(post.courseId);
                                      final courseOptions =
                                          courseProvider.courseOptionsMap;

                                      return PostCard(
                                        post: post,
                                        courseName: courseName,
                                        isBookmarked: true,
                                        onBookmarkTap: toggleBookmark,
                                        onTap: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => DetailPostScreen(
                                                post: post,
                                                courseName: courseName,
                                                courseOptions:
                                                    courseOptions.isEmpty
                                                        ? null
                                                        : courseOptions,
                                                isBookmarked: true,
                                                onBookmarkTap: toggleBookmark,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ],
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFFFFFFF),
                                        Color(0xFFFCEEEB),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.sunriseBlush
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.tips_and_updates_outlined,
                                        color: AppColors.primaryMaroon,
                                        size: 20,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'TIPS UNHASPACE',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.6,
                                                color: AppColors.primaryMaroon,
                                              ),
                                            ),
                                            SizedBox(height: 2),
                                            Text(
                                              'Ketuk ikon bookmark pada informasi apa pun di Beranda untuk menyimpannya di sini.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: AppColors.textSecondary,
                                                height: 1.4,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedFilterPill extends StatelessWidget {
  const _SavedFilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isSelected ? AppColors.surfaceWhite : AppColors.textPrimary,
        ),
      ),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: AppColors.primaryMaroon,
      backgroundColor: AppColors.surfaceWhite,
      side: BorderSide(
        color: isSelected ? AppColors.primaryMaroon : AppColors.borderLight,
      ),
      shape: const StadiumBorder(),
      onSelected: (_) => onTap(),
    );
  }
}

class _DeletedPostBookmarkCard extends StatelessWidget {
  const _DeletedPostBookmarkCard({
    super.key,
    required this.onRemove,
  });

  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.textSecondary,
        ),
        title: const Text(
          'Publikasi sudah dihapus',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text(
          'Informasi ini telah dihapus oleh pembuat atau administrator.',
        ),
        trailing: TextButton(
          onPressed: onRemove,
          child: const Text(
            'Hapus',
            style: TextStyle(color: AppColors.errorRed),
          ),
        ),
      ),
    );
  }
}
