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
import '../../widgets/unhaspace_header.dart';
import '../admin/manage_courses_screen.dart';
import '../post/create_post_screen.dart';
import '../post/detail_post_screen.dart';

/// Halaman daftar mata kuliah, pilihan "Mata Kuliah Saya", filter prodi,
/// dan publikasi per mata kuliah (`FR-08`).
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
  String? _selectedProgramStudy;
  bool _prodiInitialized = false;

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

  String? _resolveDropdownValue(
    List<String> availableProdis,
    String userProdi,
  ) {
    if (!_prodiInitialized && availableProdis.isNotEmpty) {
      _prodiInitialized = true;
      final normalizedUser = userProdi.trim().toLowerCase();
      for (final prodi in availableProdis) {
        if (prodi.toLowerCase() == normalizedUser) {
          _selectedProgramStudy = prodi;
          break;
        }
      }
    }
    if (_selectedProgramStudy != null &&
        !availableProdis.contains(_selectedProgramStudy)) {
      return null;
    }
    return _selectedProgramStudy;
  }

  Future<void> _toggleEnroll(CourseModel course) async {
    final authProvider = context.read<AuthProvider>();
    final wasEnrolled = authProvider.isEnrolledInCourse(course.courseId);
    final success = await authProvider.toggleEnrolledCourse(course.courseId);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (wasEnrolled
                  ? 'Berhenti mengikuti ${course.courseName}.'
                  : 'Mengikuti ${course.courseName}.')
              : (authProvider.errorMessage ??
                  'Gagal memperbarui mata kuliah yang diikuti.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isAdmin = authProvider.isAdmin;
    final courseProvider = context.watch<CourseProvider>();
    final postProvider = context.watch<PostProvider>();
    final state = courseProvider.state;
    final courses = courseProvider.courses;

    final availableProdis = courseProvider.availableProgramStudies;
    final userProdi = authProvider.currentUser?.programStudy ?? '';
    final activeProdi = _resolveDropdownValue(availableProdis, userProdi);

    final enrolledIds = authProvider.enrolledCourseIds.toSet();
    final myCourses =
        courses.where((c) => enrolledIds.contains(c.courseId)).toList();
    final filteredCourses = courseProvider.coursesByProgramStudy(activeProdi);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            UnhaspaceHeader(
              sectionLabel: 'Mata Kuliah',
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
                    icon: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: AppColors.primaryMaroon,
                    ),
                  ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryMaroon,
                onRefresh: courseProvider.refreshCourses,
                child: _buildBody(
                  context: context,
                  courseProvider: courseProvider,
                  postProvider: postProvider,
                  isAdmin: isAdmin,
                  courses: courses,
                  myCourses: myCourses,
                  filteredCourses: filteredCourses,
                  availableProdis: availableProdis,
                  activeProdi: activeProdi,
                  enrolledIds: enrolledIds,
                  stateIsLoading: state.isLoading && !state.hasData,
                  stateError: state.hasError && !state.hasData
                      ? state.errorMessage
                      : null,
                ),
              ),
            ),
          ],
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
    required List<CourseModel> myCourses,
    required List<CourseModel> filteredCourses,
    required List<String> availableProdis,
    required String? activeProdi,
    required Set<String> enrolledIds,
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

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        if (myCourses.isNotEmpty) ...[
          Text(
            'Mata Kuliah Saya (${myCourses.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < myCourses.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _CourseCardItem(
              course: myCourses[i],
              postCount: postProvider.postsByCourse(myCourses[i].courseId).length,
              isEnrolled: true,
              onToggleEnroll: () => _toggleEnroll(myCourses[i]),
              onTap: () => _openCoursePosts(context, myCourses[i]),
            ),
          ],
          const SizedBox(height: 22),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                'Jelajahi & Pilih Mata Kuliah',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String?>(
          key: const Key('courses_prodi_filter_dropdown'),
          initialValue: activeProdi,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Filter Program Studi',
            prefixIcon: Icon(Icons.school_outlined),
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('Semua Program Studi'),
            ),
            ...availableProdis.map(
              (prodi) => DropdownMenuItem<String?>(
                value: prodi,
                child: Text(prodi, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedProgramStudy = value;
            });
          },
        ),
        const SizedBox(height: 12),
        if (filteredCourses.isEmpty)
          const Card(
            child: EmptyStateWidget(
              icon: Icons.filter_list_off_rounded,
              title: 'Tidak Ada Mata Kuliah',
              subtitle: 'Tidak ada mata kuliah pada program studi ini.',
            ),
          )
        else
          for (var i = 0; i < filteredCourses.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _CourseCardItem(
              course: filteredCourses[i],
              postCount:
                  postProvider.postsByCourse(filteredCourses[i].courseId).length,
              isEnrolled: enrolledIds.contains(filteredCourses[i].courseId),
              onToggleEnroll: () => _toggleEnroll(filteredCourses[i]),
              onTap: () => _openCoursePosts(context, filteredCourses[i]),
            ),
          ],
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFEFE9E2)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: AppColors.primaryMaroon,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan Mahasiswa',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Pilih mata kuliah yang Anda ikuti untuk memfilter feed Beranda dan membuka akses unggah informasi.',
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
    );
  }

  void _openCoursePosts(BuildContext context, CourseModel course) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoursePostsScreen(
          course: course,
          isBookmarkedSelector: widget.isBookmarkedSelector,
          onBookmarkTap: widget.onBookmarkTap,
        ),
      ),
    );
  }
}

class _CourseCardItem extends StatelessWidget {
  const _CourseCardItem({
    required this.course,
    required this.postCount,
    required this.isEnrolled,
    required this.onToggleEnroll,
    required this.onTap,
  });

  final CourseModel course;
  final int postCount;
  final bool isEnrolled;
  final VoidCallback onToggleEnroll;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEFE9E2)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blushTint.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        course.courseCode.isEmpty ? 'MK' : course.courseCode,
                        style: const TextStyle(
                          color: AppColors.primaryMaroon,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.courseName,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            course.programStudy,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundCream,
                        borderRadius: BorderRadius.circular(999),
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
                    const Spacer(),
                    ActionChip(
                      key: Key('enroll_course_${course.courseId}'),
                      avatar: Icon(
                        isEnrolled
                            ? Icons.check_circle_rounded
                            : Icons.add_circle_outline_rounded,
                        size: 16,
                        color: isEnrolled
                            ? AppColors.surfaceWhite
                            : AppColors.primaryMaroon,
                      ),
                      label: Text(
                        isEnrolled ? 'Diikuti' : 'Ikuti',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isEnrolled
                              ? AppColors.surfaceWhite
                              : AppColors.primaryMaroon,
                        ),
                      ),
                      backgroundColor: isEnrolled
                          ? AppColors.primaryMaroon
                          : AppColors.surfaceWhite,
                      side: const BorderSide(color: AppColors.primaryMaroon),
                      shape: const StadiumBorder(),
                      onPressed: onToggleEnroll,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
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
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final posts = postProvider.postsByCourse(course.courseId);
    final isEnrolled = authProvider.isEnrolledInCourse(course.courseId);
    final canUpload = authProvider.isAdmin || isEnrolled;
    final allowedCourseOptions = authProvider.isAdmin
        ? courseProvider.courseOptionsMap
        : courseProvider.enrolledCourseOptions(authProvider.enrolledCourseIds);

    final enrollNotice = Container(
      key: const Key('course_posts_enroll_notice'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.primaryMaroon,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Ikuti mata kuliah ini terlebih dahulu untuk mengunggah informasi atau tugas.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            key: const Key('course_posts_enroll_button'),
            onPressed: () =>
                authProvider.toggleEnrolledCourse(course.courseId),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Ikuti'),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(course.courseName),
      ),
      body: posts.isEmpty
          ? EmptyStateWidget(
              icon: Icons.article_outlined,
              title: 'Belum Ada Informasi',
              subtitle: canUpload
                  ? 'Belum ada publikasi untuk mata kuliah ini. Tekan + untuk menambahkan.'
                  : 'Belum ada publikasi untuk mata kuliah ini.',
              action: canUpload ? null : enrollNotice,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              itemCount: posts.length + (canUpload ? 0 : 1),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (!canUpload && index == 0) {
                  return enrollNotice;
                }
                final post = posts[canUpload ? index : index - 1];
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
                          courseOptions: allowedCourseOptions,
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
      floatingActionButton: canUpload
          ? FloatingActionButton(
              key: const Key('course_create_post_fab'),
              backgroundColor: AppColors.primaryMaroon,
              foregroundColor: AppColors.surfaceWhite,
              tooltip: 'Buat Informasi',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CreatePostScreen(
                      courseOptions: allowedCourseOptions,
                      initialCourseId: course.courseId,
                    ),
                  ),
                );
              },
              child: const Icon(Icons.add_rounded),
            )
          : null,
    );
  }
}
