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
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFEFE9E2)),
            boxShadow: AppColors.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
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
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.blushTint.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          resolvedCourse,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryMaroon,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  activePost.title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primaryMaroon,
                      child: Text(
                        (activePost.authorName.trim().isEmpty
                                ? 'M'
                                : activePost.authorName.trim()[0])
                            .toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.surfaceWhite,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activePost.authorName.isEmpty
                                ? 'Mahasiswa'
                                : activePost.authorName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            activePost.createdAt.formatTanggalLengkap(),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (activePost.deadline != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF5F4), Color(0xFFFCE8E6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.sunriseBlush.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.event_available_rounded,
                              color: AppColors.primaryMaroon,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'PENGUMUMAN TENGGAT',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: AppColors.primaryMaroon,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryMaroon,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                activePost.deadline!.deadlineCountdown(),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.surfaceWhite,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tanggal / Tenggat: ${activePost.deadline!.formatTanggalLengkap()}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 30, color: AppColors.borderLight),
                Text(
                  activePost.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        height: 1.6,
                      ),
                ),
                const SizedBox(height: 22),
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
