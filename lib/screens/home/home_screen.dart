import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/post_model.dart';
import '../../providers/post_provider.dart';
import '../../widgets/category_filter_bar.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_widgets.dart';
import '../post/create_post_screen.dart';
import '../post/detail_post_screen.dart';

/// Halaman utama Information Feed UNHASPACE (FR-03, FR-08, FR-13).
/// Dilengkapi slot [holidayBanner] (Orang 3) dan FAB Create Post (PRD v2.0).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.holidayBanner,
    this.onRefreshExtra,
    this.courseNameResolver,
    this.courseOptions,
    this.isBookmarkedSelector,
    this.onBookmarkTap,
  });

  final Widget? holidayBanner;
  final Future<void> Function()? onRefreshExtra;
  final String? Function(String courseId)? courseNameResolver;
  final Map<String, String>? courseOptions;
  final bool Function(String postId)? isBookmarkedSelector;
  final void Function(PostModel post)? onBookmarkTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final postProvider = context.read<PostProvider>();
      if (postProvider.state.isInitial) {
        postProvider.listenToPosts();
      }
    });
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
    final posts = postProvider.filteredPosts;

    return Scaffold(
      appBar: AppBar(
        title: const Text('UNHASPACE'),
      ),
      body: RefreshIndicator(
        color: AppColors.primaryMaroon,
        onRefresh: _handleRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: widget.holidayBanner ?? const _HolidayBannerPlaceholder(),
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
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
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
      floatingActionButton: FloatingActionButton(
        key: const Key('home_create_post_fab'),
        backgroundColor: AppColors.primaryMaroon,
        foregroundColor: AppColors.surfaceWhite,
        tooltip: 'Buat Informasi',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CreatePostScreen(
                courseOptions: widget.courseOptions,
              ),
            ),
          );
        },
        child: const Icon(Icons.add_rounded),
      ),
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
