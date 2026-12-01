import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bookmark_model.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bookmark_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../post/detail_post_screen.dart';

/// Halaman daftar publikasi yang disimpan (Bookmark) oleh pengguna (`FR-09`).
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Informasi Tersimpan'),
      ),
      body: state.isLoading && !state.hasData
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
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: resolvedItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final entry = resolvedItems[index];
                        final BookmarkModel bookmark = entry.bookmark;
                        final PostModel? post = entry.post;

                        if (post == null) {
                          return _DeletedPostBookmarkCard(
                            key: Key('deleted_bookmark_${bookmark.postId}'),
                            onRemove: () async {
                              await bookmarkProvider.removeBookmarkById(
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

                        final courseName =
                            courseProvider.getCourseNameById(post.courseId);
                        final courseOptions = courseProvider.courseOptionsMap;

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
                                  courseOptions: courseOptions.isEmpty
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
