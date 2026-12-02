import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/datetime_extension.dart';
import '../../core/theme/app_theme.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/category_badge.dart';
import 'edit_post_screen.dart';

/// Halaman Detail Informasi Publikasi beserta aksi Bookmark, Edit, dan Delete (RBAC).
class DetailPostScreen extends StatelessWidget {
  const DetailPostScreen({
    super.key,
    required this.post,
    this.courseName,
    this.courseOptions,
    this.isBookmarked = false,
    this.onBookmarkTap,
  });

  final PostModel post;
  final String? courseName;
  final Map<String, String>? courseOptions;
  final bool isBookmarked;
  final VoidCallback? onBookmarkTap;

  Future<void> _confirmDelete(
    BuildContext context,
    PostModel activePost,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Publikasi'),
          content: const Text(
            'Publikasi yang dihapus tidak dapat dikembalikan. Lanjutkan?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              key: const Key('confirm_delete_post_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorRed,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final postProvider = context.read<PostProvider>();
    final success = await postProvider.deletePost(activePost.postId);
    if (!context.mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Publikasi berhasil dihapus.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            postProvider.actionError ?? 'Gagal menghapus publikasi.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    final activePost = postProvider.getPostById(post.postId) ?? post;
    final currentUser = authProvider.currentUser;

    final canModify = currentUser != null &&
        currentUser.role.canModifyPost(
          currentUid: currentUser.uid,
          postAuthorId: activePost.authorId,
        );

    final resolvedCourse = (courseName != null && courseName!.isNotEmpty)
        ? courseName!
        : (courseOptions?[activePost.courseId] ?? activePost.courseId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Informasi'),
        actions: [
          if (onBookmarkTap != null)
            IconButton(
              key: const Key('detail_bookmark_button'),
              tooltip: isBookmarked ? 'Hapus dari Simpanan' : 'Simpan',
              onPressed: onBookmarkTap,
              icon: Icon(
                isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
              ),
            ),
          if (canModify) ...[
            IconButton(
              key: const Key('detail_edit_button'),
              tooltip: 'Edit Publikasi',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EditPostScreen(
                      post: activePost,
                      courseOptions: courseOptions,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              key: const Key('detail_delete_button'),
              tooltip: 'Hapus Publikasi',
              onPressed: postProvider.isSubmitting
                  ? null
                  : () => _confirmDelete(context, activePost),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    CategoryBadge(category: activePost.category),
                    if (resolvedCourse.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundCream,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Text(
                          resolvedCourse,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryMaroon,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  activePost.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        activePost.authorName.isEmpty
                            ? 'Mahasiswa'
                            : activePost.authorName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      activePost.createdAt.formatTanggalLengkap(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                if (activePost.deadline != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundCream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_available_rounded,
                          color: AppColors.primaryMaroon,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tanggal / Tenggat: ${activePost.deadline!.formatTanggalLengkap()}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryMaroon,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 28),
                Text(
                  activePost.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Terakhir diperbarui: ${activePost.updatedAt.formatTanggalLengkap()}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
