import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../models/post_model.dart';
import '../providers/auth_provider.dart';
import '../providers/bookmark_provider.dart';
import '../providers/course_provider.dart';
import '../providers/holiday_provider.dart';
import '../providers/post_provider.dart';
import '../widgets/holiday_banner.dart';
import '../widgets/post_card.dart';
import '../widgets/state_widgets.dart';
import 'admin/manage_courses_screen.dart';
import 'calendar/academic_calendar_screen.dart';
import 'courses/courses_screen.dart';
import 'home/home_screen.dart';
import 'post/create_post_screen.dart';
import 'post/detail_post_screen.dart';
import 'profile/profile_screen.dart';
import 'saved/saved_screen.dart';
import 'search/search_screen.dart';

/// Navigasi utama aplikasi dengan 5 menu Bottom Navigation Bar:
/// Home, Courses, Search, Saved, dan Profile (PRD v2.0).
/// Aksi buat postingan baru menggunakan Floating Action Button (+) di Home/Courses.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
    this.homePage,
    this.coursesPage,
    this.searchPage,
    this.savedPage,
    this.profilePage,
  });

  final int initialIndex;
  final Widget? homePage;
  final Widget? coursesPage;
  final Widget? searchPage;
  final Widget? savedPage;
  final Widget? profilePage;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex =
        widget.initialIndex >= 4 ? 3 : widget.initialIndex.clamp(0, 3);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final courseProvider = context.read<CourseProvider>();
      if (courseProvider.state.isInitial) {
        courseProvider.listenToCourses();
      }
      final holidayProvider = context.read<HolidayProvider>();
      if (holidayProvider.state.isInitial) {
        holidayProvider.loadUpcomingHolidays();
      }
      final uid = context.read<AuthProvider>().currentUid ?? '';
      if (uid.isNotEmpty) {
        context.read<BookmarkProvider>().listenToBookmarks(uid);
      }
    });
  }

  Future<void> _handleBookmarkTap(PostModel post) async {
    final uid = context.read<AuthProvider>().currentUid ?? '';
    await context.read<BookmarkProvider>().toggleBookmark(
          userId: uid,
          post: post,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final bookmarkProvider = context.watch<BookmarkProvider>();
    final holidayProvider = context.watch<HolidayProvider>();
    final enrolledCourseIds = authProvider.enrolledCourseIds;
    final uploadCourseOptions = authProvider.isAdmin
        ? courseProvider.courseOptionsMap
        : courseProvider.enrolledCourseOptions(enrolledCourseIds);

    final pages = <Widget>[
      widget.homePage ??
          HomeScreen(
            holidayBanner: const HolidayBanner(),
            onRefreshExtra: holidayProvider.loadUpcomingHolidays,
            courseNameResolver: courseProvider.getCourseNameById,
            courseOptions: courseProvider.courses.isEmpty
                ? null
                : uploadCourseOptions,
            isBookmarkedSelector: bookmarkProvider.isBookmarked,
            onBookmarkTap: _handleBookmarkTap,
            enrolledCourseIds: enrolledCourseIds,
            showFloatingActionButton: false,
            onExploreCoursesTap: () {
              setState(() {
                _currentIndex = 1;
              });
            },
            onOpenSearch: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => widget.searchPage ?? const SearchScreen(),
                ),
              );
            },
            onOpenCalendar: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AcademicCalendarScreen(
                    enrolledCourseIds: enrolledCourseIds,
                  ),
                ),
              );
            },
          ),
      widget.coursesPage ??
          CoursesScreen(
            isBookmarkedSelector: bookmarkProvider.isBookmarked,
            onBookmarkTap: _handleBookmarkTap,
          ),
      widget.savedPage ?? const SavedScreen(),
      widget.profilePage ??
          ProfileScreen(
            onOpenManageCourses: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ManageCoursesScreen(),
                ),
              );
            },
            userPostsSection: _UserPostsHistorySection(
              isBookmarkedSelector: bookmarkProvider.isBookmarked,
              onBookmarkTap: _handleBookmarkTap,
            ),
          ),
    ];

    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: _FloatingNavDock(
                key: const Key('main_bottom_nav'),
                currentIndex: _currentIndex,
                onSelectTab: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                onTapCreate: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CreatePostScreen(
                        courseOptions: courseProvider.courses.isEmpty
                            ? null
                            : uploadCourseOptions,
                        onExploreCoursesTap: () {
                          setState(() {
                            _currentIndex = 1;
                          });
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingNavDock extends StatelessWidget {
  const _FloatingNavDock({
    super.key,
    required this.currentIndex,
    required this.onSelectTab,
    required this.onTapCreate,
  });

  final int currentIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onTapCreate;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFEFE9E2)),
        boxShadow: AppColors.dockShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _DockNavItem(
              icon: Icons.home_outlined,
              activeIcon: Icons.home_rounded,
              label: 'Beranda',
              isActive: currentIndex == 0,
              onTap: () => onSelectTab(0),
            ),
          ),
          Expanded(
            child: _DockNavItem(
              icon: Icons.menu_book_outlined,
              activeIcon: Icons.menu_book_rounded,
              label: 'Mata Kuliah',
              isActive: currentIndex == 1,
              onTap: () => onSelectTab(1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Material(
              color: AppColors.primaryMaroon,
              shape: const CircleBorder(),
              elevation: 4,
              shadowColor: AppColors.primaryMaroon.withValues(alpha: 0.35),
              child: InkWell(
                key: const Key('dock_create_post_button'),
                customBorder: const CircleBorder(),
                onTap: onTapCreate,
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.add_rounded,
                    color: AppColors.surfaceWhite,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _DockNavItem(
              icon: Icons.bookmark_border_rounded,
              activeIcon: Icons.bookmark_rounded,
              label: 'Tersimpan',
              isActive: currentIndex == 2,
              onTap: () => onSelectTab(2),
            ),
          ),
          Expanded(
            child: _DockNavItem(
              icon: Icons.person_outline_rounded,
              activeIcon: Icons.person_rounded,
              label: 'Profil',
              isActive: currentIndex == 3,
              onTap: () => onSelectTab(3),
            ),
          ),
        ],
      ),
    );
  }
}

class _DockNavItem extends StatelessWidget {
  const _DockNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              size: 22,
              color: isActive
                  ? AppColors.primaryMaroon
                  : AppColors.textSecondary,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive
                    ? AppColors.primaryMaroon
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: isActive ? 4 : 0,
              height: 4,
              decoration: const BoxDecoration(
                color: AppColors.primaryMaroon,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserPostsHistorySection extends StatefulWidget {
  const _UserPostsHistorySection({
    required this.isBookmarkedSelector,
    required this.onBookmarkTap,
  });

  final bool Function(String postId) isBookmarkedSelector;
  final Future<void> Function(PostModel post) onBookmarkTap;

  @override
  State<_UserPostsHistorySection> createState() =>
      _UserPostsHistorySectionState();
}

class _UserPostsHistorySectionState extends State<_UserPostsHistorySection> {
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

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final uid = authProvider.currentUid ?? '';
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final userPosts = postProvider.postsByUser(uid);
    final allowedCourseOptions = authProvider.isAdmin
        ? courseProvider.courseOptionsMap
        : courseProvider.enrolledCourseOptions(authProvider.enrolledCourseIds);

    if (postProvider.state.isLoading && !postProvider.state.hasData) {
      return const Card(
        child: LoadingWidget(message: 'Memuat riwayat publikasi...'),
      );
    }

    if (userPosts.isEmpty) {
      return const Card(
        child: EmptyStateWidget(
          icon: Icons.article_outlined,
          title: 'Belum Ada Riwayat Publikasi',
          subtitle: 'Publikasi informasi yang Anda buat akan tampil di sini.',
        ),
      );
    }

    return Column(
      children: [
        for (var i = 0; i < userPosts.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          PostCard(
            post: userPosts[i],
            courseName: courseProvider.getCourseNameById(userPosts[i].courseId),
            isBookmarked: widget.isBookmarkedSelector(userPosts[i].postId),
            onBookmarkTap: () => widget.onBookmarkTap(userPosts[i]),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetailPostScreen(
                    post: userPosts[i],
                    courseName:
                        courseProvider.getCourseNameById(userPosts[i].courseId),
                    courseOptions: allowedCourseOptions,
                    isBookmarked:
                        widget.isBookmarkedSelector(userPosts[i].postId),
                    onBookmarkTap: () => widget.onBookmarkTap(userPosts[i]),
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
