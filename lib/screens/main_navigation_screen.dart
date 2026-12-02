import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
    _currentIndex = widget.initialIndex.clamp(0, 4);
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
            onExploreCoursesTap: () {
              setState(() {
                _currentIndex = 1;
              });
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
      widget.searchPage ?? const SearchScreen(),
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
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        key: const Key('main_bottom_nav'),
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.menu_book_outlined),
            activeIcon: Icon(Icons.menu_book_rounded),
            label: 'Courses',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search_outlined),
            activeIcon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark_border_rounded),
            activeIcon: Icon(Icons.bookmark_rounded),
            label: 'Saved',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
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
