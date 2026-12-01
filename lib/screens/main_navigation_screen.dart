import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/course_provider.dart';
import '../providers/post_provider.dart';
import '../widgets/post_card.dart';
import '../widgets/state_widgets.dart';
import 'admin/manage_courses_screen.dart';
import 'courses/courses_screen.dart';
import 'home/home_screen.dart';
import 'post/detail_post_screen.dart';
import 'profile/profile_screen.dart';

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
    });
  }

  @override
  Widget build(BuildContext context) {
    final courseProvider = context.watch<CourseProvider>();
    final courseOptions = courseProvider.courseOptionsMap;

    final pages = <Widget>[
      widget.homePage ??
          HomeScreen(
            courseNameResolver: courseProvider.getCourseNameById,
            courseOptions: courseOptions.isEmpty ? null : courseOptions,
          ),
      widget.coursesPage ?? const CoursesScreen(),
      widget.searchPage ??
          const _ModulePlaceholderPage(
            title: 'Search',
            icon: Icons.search_rounded,
            message:
                'Pencarian & Filter Informasi (modul Orang 3) akan terpasang di tab ini.',
          ),
      widget.savedPage ??
          const _ModulePlaceholderPage(
            title: 'Saved',
            icon: Icons.bookmark_border_rounded,
            message:
                'Daftar Informasi Tersimpan (modul Orang 3) akan terpasang di tab ini.',
          ),
      widget.profilePage ??
          ProfileScreen(
            onOpenManageCourses: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ManageCoursesScreen(),
                ),
              );
            },
            userPostsSection: const _UserPostsHistorySection(),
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
  const _UserPostsHistorySection();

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
    final uid = context.watch<AuthProvider>().currentUid ?? '';
    final postProvider = context.watch<PostProvider>();
    final courseProvider = context.watch<CourseProvider>();
    final userPosts = postProvider.postsByUser(uid);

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
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetailPostScreen(
                    post: userPosts[i],
                    courseName:
                        courseProvider.getCourseNameById(userPosts[i].courseId),
                    courseOptions: courseProvider.courseOptionsMap,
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

class _ModulePlaceholderPage extends StatelessWidget {
  const _ModulePlaceholderPage({
    required this.title,
    required this.icon,
    required this.message,
  });

  final String title;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: EmptyStateWidget(
        icon: icon,
        title: 'Menu $title',
        subtitle: message,
      ),
    );
  }
}
