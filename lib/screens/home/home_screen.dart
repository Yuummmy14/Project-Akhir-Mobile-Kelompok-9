import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/post_model.dart';
import '../../providers/post_provider.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/home_highlight_banner.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../../widgets/unhaspace_header.dart';
import '../post/create_post_screen.dart';
import '../post/detail_post_screen.dart';

/// Halaman utama Information Feed UNHASPACE (FR-03, FR-08, FR-13).
/// Dilengkapi slot [holidayBanner] (Orang 3), toggle "Matkul Saya" / "Semua Info",
/// dan FAB Create Post (PRD v2.0).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.holidayBanner,
    this.onRefreshExtra,
    this.courseNameResolver,
    this.courseOptions,
    this.isBookmarkedSelector,
    this.onBookmarkTap,
    this.enrolledCourseIds = const <String>[],
    this.onExploreCoursesTap,
    this.onOpenCalendar,
    this.onOpenSearch,
    this.showFloatingActionButton = true,
  });

  final Widget? holidayBanner;
  final Future<void> Function()? onRefreshExtra;
  final String? Function(String courseId)? courseNameResolver;
  final Map<String, String>? courseOptions;
  final bool Function(String postId)? isBookmarkedSelector;
  final void Function(PostModel post)? onBookmarkTap;
  final List<String> enrolledCourseIds;
  final VoidCallback? onExploreCoursesTap;
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onOpenSearch;
  final bool showFloatingActionButton;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late bool _onlyMyCourses;

  @override
  void initState() {
    super.initState();
    _onlyMyCourses = widget.enrolledCourseIds.isNotEmpty;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final postProvider = context.read<PostProvider>();
      if (postProvider.state.isInitial) {
        postProvider.listenToPosts();
      }
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enrolledCourseIds.isEmpty &&
        widget.enrolledCourseIds.isNotEmpty) {
      _onlyMyCourses = true;
    } else if (oldWidget.enrolledCourseIds.isNotEmpty &&
        widget.enrolledCourseIds.isEmpty) {
      _onlyMyCourses = false;
    }
  }

  Future<void> _handleRefresh() async {
    final postProvider = context.read<PostProvider>();
    await postProvider.refreshPosts();
    if (widget.onRefreshExtra != null) {
      await widget.onRefreshExtra!();
    }
  }

  String? _resolveCourseName(String courseId) {
    if (widget.courseNameResolver != null) {
      return widget.courseNameResolver!(courseId);
    }
    return widget.courseOptions?[courseId] ?? kDefaultCourseOptions[courseId];
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final state = postProvider.state;
    final enrolledSet = widget.enrolledCourseIds.toSet();
    final basePosts = postProvider.filteredPosts;
    final posts = (_onlyMyCourses && enrolledSet.isNotEmpty)
        ? basePosts.where((p) => enrolledSet.contains(p.courseId)).toList()
        : (_onlyMyCourses && enrolledSet.isEmpty
            ? const <PostModel>[]
            : basePosts);

    final bannerPosts = (_onlyMyCourses && enrolledSet.isNotEmpty)
        ? postProvider.allPosts
            .where((p) => enrolledSet.contains(p.courseId))
            .toList()
        : postProvider.allPosts;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            UnhaspaceHeader(
              sectionLabel: 'Beranda',
              actions: [
                if (widget.onOpenCalendar != null)
                  IconButton(
                    key: const Key('home_calendar_icon_button'),
                    tooltip: 'Kalender Akademik',
                    icon: const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.primaryMaroon,
                    ),
                    onPressed: widget.onOpenCalendar,
                  ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryMaroon,
                onRefresh: _handleRefresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (widget.onOpenSearch != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                          child: InkWell(
                            key: const Key('home_search_bar'),
                            onTap: widget.onOpenSearch,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 46,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceWhite,
                                borderRadius: BorderRadius.circular(999),
                                border:
                                    Border.all(color: const Color(0xFFEFE9E2)),
                                boxShadow: AppColors.cardShadow,
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Cari informasi perkuliahan...',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CategoryFilterBar(
                          selectedCategory: postProvider.selectedCategory,
                          onSelected: postProvider.setCategoryFilter,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 14),
                        child: HomeHighlightBanner(
                          posts: bannerPosts,
                          courseNameResolver: (id) =>
                              _resolveCourseName(id) ?? id,
                          holidaySlide: widget.holidayBanner ??
                              const _HolidayBannerPlaceholder(),
                          onOpenCalendar: widget.onOpenCalendar,
                          onPostTap: (post) {
                            final isBookmarked =
                                widget.isBookmarkedSelector?.call(post.postId) ??
                                    false;
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => DetailPostScreen(
                                  post: post,
                                  courseName: _resolveCourseName(post.courseId),
                                  courseOptions: widget.courseOptions,
                                  isBookmarked: isBookmarked,
                                  onBookmarkTap: widget.onBookmarkTap != null
                                      ? () => widget.onBookmarkTap!(post)
                                      : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Informasi Terbaru',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                ChoiceChip(
                                  key: const Key('home_filter_my_courses'),
                                  label: Text(
                                    enrolledSet.isEmpty
                                        ? 'Matkul Saya'
                                        : 'Matkul Saya (${enrolledSet.length})',
                                  ),
                                  selected: _onlyMyCourses,
                                  selectedColor: AppColors.primaryMaroon,
                                  backgroundColor: AppColors.surfaceWhite,
                                  side: BorderSide(
                                    color: _onlyMyCourses
                                        ? AppColors.primaryMaroon
                                        : AppColors.borderLight,
                                  ),
                                  shape: const StadiumBorder(),
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _onlyMyCourses
                                        ? AppColors.surfaceWhite
                                        : AppColors.textPrimary,
                                  ),
                                  showCheckmark: false,
                                  onSelected: (_) {
                                    setState(() {
                                      _onlyMyCourses = true;
                                    });
                                  },
                                ),
                                const SizedBox(width: 8),
                                ChoiceChip(
                                  key: const Key('home_filter_all_posts'),
                                  label: const Text('Semua Info'),
                                  selected: !_onlyMyCourses,
                                  selectedColor: AppColors.primaryMaroon,
                                  backgroundColor: AppColors.surfaceWhite,
                                  side: BorderSide(
                                    color: !_onlyMyCourses
                                        ? AppColors.primaryMaroon
                                        : AppColors.borderLight,
                                  ),
                                  shape: const StadiumBorder(),
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: !_onlyMyCourses
                                        ? AppColors.surfaceWhite
                                        : AppColors.textPrimary,
                                  ),
                                  showCheckmark: false,
                                  onSelected: (_) {
                                    setState(() {
                                      _onlyMyCourses = false;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
            if (state.isLoading && !state.hasData)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: LoadingWidget(message: 'Memuat informasi perkuliahan...'),
              )
            else if (state.hasError && !state.hasData)
              SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorStateWidget(
                  message: state.errorMessage ?? 'Gagal memuat informasi.',
                  onRetry: postProvider.refreshPosts,
                ),
              )
            else if (_onlyMyCourses && enrolledSet.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateWidget(
                  icon: Icons.menu_book_outlined,
                  title: 'Belum Memilih Mata Kuliah',
                  subtitle:
                      'Pilih mata kuliah yang Anda ikuti di tab Courses agar feed menampilkan informasi yang relevan.',
                  action: widget.onExploreCoursesTap != null
                      ? SizedBox(
                          width: 210,
                          child: ElevatedButton.icon(
                            onPressed: widget.onExploreCoursesTap,
                            icon: const Icon(Icons.menu_book_rounded, size: 18),
                            label: const Text('Pilih Mata Kuliah'),
                          ),
                        )
                      : null,
                ),
              )
            else if (posts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyStateWidget(
                  icon: Icons.feed_outlined,
                  title: 'Belum Ada Informasi',
                  subtitle: postProvider.selectedCategory != null
                      ? 'Tidak ada informasi pada kategori ini.'
                      : 'Tekan tombol + di kanan bawah untuk membagikan informasi baru.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverList.separated(
                  itemCount: posts.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    final isBookmarked =
                        widget.isBookmarkedSelector?.call(post.postId) ?? false;

                    return PostCard(
                      post: post,
                      courseName: _resolveCourseName(post.courseId),
                      isBookmarked: isBookmarked,
                      onBookmarkTap: widget.onBookmarkTap != null
                          ? () => widget.onBookmarkTap!(post)
                          : null,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DetailPostScreen(
                              post: post,
                              courseName: _resolveCourseName(post.courseId),
                              courseOptions: widget.courseOptions,
                              isBookmarked: isBookmarked,
                              onBookmarkTap: widget.onBookmarkTap != null
                                  ? () => widget.onBookmarkTap!(post)
                                  : null,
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
      ),
            ),
          ],
        ),
      ),
      floatingActionButton: widget.showFloatingActionButton
          ? FloatingActionButton(
              key: const Key('home_create_post_fab'),
              backgroundColor: AppColors.primaryMaroon,
              foregroundColor: AppColors.surfaceWhite,
              tooltip: 'Buat Informasi',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CreatePostScreen(
                      courseOptions: widget.courseOptions,
                      onExploreCoursesTap: widget.onExploreCoursesTap,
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

class _HolidayBannerPlaceholder extends StatelessWidget {
  const _HolidayBannerPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryMaroon,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.event_note_rounded,
            color: AppColors.surfaceWhite,
            size: 28,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Info Hari Libur Akademik',
                  style: TextStyle(
                    color: AppColors.surfaceWhite,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'HolidayBanner (Nager.Date API) akan tampil di sini setelah integrasi modul Orang 3.',
                  style: TextStyle(
                    color: AppColors.backgroundCream,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
