import 'package:flutter/material.dart';

import '../../widgets/state_widgets.dart';
import 'profile/profile_screen.dart';

/// Navigasi utama aplikasi dengan 5 menu Bottom Navigation Bar:
/// Home, Courses, Search, Saved, dan Profile (PRD v2.0).
/// Aksi buat postingan baru menggunakan Floating Action Button (+) di Home/Courses.
///
/// Parameter tab opsional memudahkan integrasi modul Orang 2 dan Orang 3
/// pada Milestone 2 tanpa bentrok file.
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
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      widget.homePage ??
          const _ModulePlaceholderPage(
            title: 'Home',
            icon: Icons.home_outlined,
            message:
                'Information Feed, HolidayBanner & FAB Create Post (modul Orang 2 & Orang 3) akan terpasang di tab ini.',
          ),
      widget.coursesPage ??
          const _ModulePlaceholderPage(
            title: 'Courses',
            icon: Icons.menu_book_outlined,
            message:
                'Daftar Mata Kuliah & Filter (modul Orang 3) akan terpasang di tab ini.',
          ),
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
      widget.profilePage ?? const ProfileScreen(),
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
