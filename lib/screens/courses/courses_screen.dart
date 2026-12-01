import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/course_model.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../admin/manage_courses_screen.dart';
import '../post/create_post_screen.dart';
import '../post/detail_post_screen.dart';

/// Halaman daftar mata kuliah dan filter publikasi per mata kuliah (`FR-08`).
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({
    super.key,
    this.isBookmarkedSelector,
    this.onBookmarkTap,
  });

  final bool Function(String postId)? isBookmarkedSelector;
  final void Function(PostModel post)? onBookmarkTap;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final courseProvider = context.read<CourseProvider>();
      if (courseProvider.state.isInitial) {
        courseProvider.listenToCourses();
      }
      final postProvider = context.read<PostProvider>();
      if (postProvider.state.isInitial) {
        postProvider.listenToPosts();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final courseProvider = context.watch<CourseProvider>();
    final postProvider = context.watch<PostProvider>();
    final state = courseProvider.state;
    final courses = courseProvider.courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mata Kuliah'),
        actions: [
          if (isAdmin)
            IconButton(
              key: const Key('courses_manage_admin_button'),
              tooltip: 'Kelola Mata Kuliah',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ManageCoursesScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryMaroon,
        onRefresh: courseProvider.refreshCourses,
        child: _buildBody(
          context: context,
          courseProvider: courseProvider,
          postProvider: postProvider,
          isAdmin: isAdmin,
          courses: courses,
          stateIsLoading: state.isLoading && !state.hasData,
          stateError:
              state.hasError && !state.hasData ? state.errorMessage : null,
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required CourseProvider courseProvider,
    required PostProvider postProvider,
    required bool isAdmin,
    required List<CourseModel> courses,
    required bool stateIsLoading,
    required String? stateError,
  }) {
    if (stateIsLoading) {
      return const LoadingWidget(message: 'Memuat daftar mata kuliah...');
    }

    if (stateError != null) {
      return ErrorStateWidget(
        message: stateError,
        onRetry: courseProvider.refreshCourses,
      );
    }

    if (courses.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 60),
          EmptyStateWidget(
            icon: Icons.menu_book_outlined,
            title: 'Belum Ada Mata Kuliah',
            subtitle: isAdmin
                ? 'Tambahkan mata kuliah atau gunakan Seed Data Awal di menu Kelola Mata Kuliah.'
                : 'Daftar mata kuliah belum tersedia. Hubungi administrator.',
            action: isAdmin
                ? SizedBox(
                    width: 210,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ManageCoursesScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: const Text('Kelola Mata Kuliah'),
                    ),
                  )
                : null,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: courses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final course = courses[index];
        final postCount = postProvider.postsByCourse(course.courseId).length;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CoursePostsScreen(
                    course: course,
                    isBookmarkedSelector: widget.isBookmarkedSelector,
                    onBookmarkTap: widget.onBookmarkTap,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMaroon.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primaryMaroon.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      course.courseCode.isEmpty ? 'MK' : course.courseCode,
                      style: const TextStyle(
                        color: AppColors.primaryMaroon,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.courseName,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          course.programStudy,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundCream,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.borderLight),
                    ),
                    child: Text(
                      '$postCount info',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Halaman daftar publikasi yang terkait dengan satu mata kuliah terpilih.
class CoursePostsScreen extends StatelessWidget {
  const CoursePostsScreen({
    super.key,
    required this.course,
    this.isBookmarkedSelector,
    this.onBookmarkTap,
  });

  final CourseModel course;
  final bool Function(String postId)? isBookmarkedSelector;
  final void Function(PostModel post)? onBookmarkTap;

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final posts = postProvider.postsByCourse(course.courseId);

    return Scaffold(
      appBar: AppBar(
        title: Text(course.courseName),
      ),
      body: posts.isEmpty
          ? const EmptyStateWidget(
              icon: Icons.article_outlined,
              title: 'Belum Ada Informasi',
              subtitle:
                  'Belum ada publikasi untuk mata kuliah ini. Tekan + untuk menambahkan.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: posts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final post = posts[index];
                final isBookmarked =
                    isBookmarkedSelector?.call(post.postId) ?? false;

                return PostCard(
                  post: post,
                  courseName: course.courseName,
                  isBookmarked: isBookmarked,
                  onBookmarkTap:
                      onBookmarkTap != null ? () => onBookmarkTap!(post) : null,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DetailPostScreen(
                          post: post,
                          courseName: course.courseName,
                          courseOptions: courseProvider.courseOptionsMap,
                          isBookmarked: isBookmarked,
                          onBookmarkTap: onBookmarkTap != null
                              ? () => onBookmarkTap!(post)
                              : null,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primaryMaroon,
        foregroundColor: AppColors.surfaceWhite,
        tooltip: 'Buat Informasi',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CreatePostScreen(
                courseOptions: courseProvider.courseOptionsMap,
              ),
            ),
          );
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
