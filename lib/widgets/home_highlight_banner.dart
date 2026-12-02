import 'package:flutter/material.dart';

import '../core/enums/post_category.dart';
import '../core/extensions/datetime_extension.dart';
import '../core/theme/app_theme.dart';
import '../models/post_model.dart';

/// Smart Banner Carousel 3-slide di bagian atas Beranda:
/// 1) Deadline Terdekat, 2) Pengumuman Terbaru, 3) Info Hari Libur Nasional.
class HomeHighlightBanner extends StatefulWidget {
  const HomeHighlightBanner({
    super.key,
    required this.posts,
    this.courseNameResolver,
    this.holidaySlide,
    this.onOpenCalendar,
    this.onPostTap,
  });

  final List<PostModel> posts;
  final String Function(String courseId)? courseNameResolver;
  final Widget? holidaySlide;
  final VoidCallback? onOpenCalendar;
  final void Function(PostModel post)? onPostTap;

  @override
  State<HomeHighlightBanner> createState() => _HomeHighlightBannerState();
}

class _HomeHighlightBannerState extends State<HomeHighlightBanner> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  PostModel? _findNearestDeadline(DateTime now) {
    final upcoming = widget.posts
        .where((post) => post.deadline != null && !post.deadline!.isBefore(now))
        .toList()
      ..sort((a, b) => a.deadline!.compareTo(b.deadline!));
    return upcoming.isEmpty ? null : upcoming.first;
  }

  PostModel? _findLatestAnnouncement() {
    final announcements = widget.posts
        .where((post) => post.category == PostCategory.announcement)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return announcements.isEmpty ? null : announcements.first;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final nearestDeadline = _findNearestDeadline(now);
    final latestAnnouncement = _findLatestAnnouncement();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 122,
          child: PageView(
            key: const Key('home_highlight_pageview'),
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentPage = index),
            children: [
              _buildDeadlineSlide(context, nearestDeadline, now),
              _buildAnnouncementSlide(context, latestAnnouncement),
              _buildHolidaySlide(context),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(3, (index) {
                  final active = _currentPage == index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 6),
                    width: active ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primaryMaroon
                          : AppColors.borderLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
              const Spacer(),
              if (widget.onOpenCalendar != null)
                TextButton.icon(
                  key: const Key('banner_open_calendar_button'),
                  onPressed: widget.onOpenCalendar,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.primaryMaroon,
                  ),
                  icon: const Icon(Icons.calendar_month_rounded, size: 16),
                  label: const Text(
                    'Kalender Akademik',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDeadlineSlide(
    BuildContext context,
    PostModel? post,
    DateTime now,
  ) {
    final courseName = post == null
        ? ''
        : (widget.courseNameResolver?.call(post.courseId) ?? post.courseId);

    return _BannerSlideCard(
      key: const Key('banner_slide_deadline'),
      gradientColors: const [AppColors.primaryMaroon, Color(0xFF9C1F37)],
      badgeIcon: Icons.alarm_rounded,
      badgeLabel: 'Deadline Terdekat',
      trailingBadge: post?.deadline?.deadlineCountdown(now: now),
      title: post?.title ?? 'Tidak ada deadline mendesak',
      subtitle: post != null
          ? '$courseName • ${post.deadline!.formatTanggalLengkap()}'
          : 'Semua tugas & jadwalmu aman untuk saat ini.',
      onTap: post != null && widget.onPostTap != null
          ? () => widget.onPostTap!(post)
          : widget.onOpenCalendar,
    );
  }

  Widget _buildAnnouncementSlide(BuildContext context, PostModel? post) {
    final courseName = post == null
        ? ''
        : (widget.courseNameResolver?.call(post.courseId) ?? post.courseId);

    return _BannerSlideCard(
      key: const Key('banner_slide_announcement'),
      gradientColors: const [Color(0xFF1E3A5F), Color(0xFF2E5984)],
      badgeIcon: Icons.campaign_rounded,
      badgeLabel: 'Pengumuman Terbaru',
      trailingBadge: post?.createdAt.timeAgo(),
      title: post?.title ?? 'Belum ada pengumuman terbaru',
      subtitle: post != null
          ? '$courseName • ${post.description}'
          : 'Info pengumuman penting akan tampil di sini.',
      onTap: post != null && widget.onPostTap != null
          ? () => widget.onPostTap!(post)
          : null,
    );
  }

  Widget _buildHolidaySlide(BuildContext context) {
    if (widget.holidaySlide != null) {
      return KeyedSubtree(
        key: const Key('banner_slide_holiday'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GestureDetector(
            onTap: widget.onOpenCalendar,
            child: widget.holidaySlide,
          ),
        ),
      );
    }

    return _BannerSlideCard(
      key: const Key('banner_slide_holiday'),
      gradientColors: const [Color(0xFF5D4037), Color(0xFF795548)],
      badgeIcon: Icons.celebration_rounded,
      badgeLabel: 'Hari Libur Nasional',
      title: 'Cek Kalender Akademik',
      subtitle: 'Lihat jadwal hari libur nasional & seluruh tenggat kuliah.',
      onTap: widget.onOpenCalendar,
    );
  }
}

class _BannerSlideCard extends StatelessWidget {
  const _BannerSlideCard({
    super.key,
    required this.gradientColors,
    required this.badgeIcon,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    this.trailingBadge,
    this.onTap,
  });

  final List<Color> gradientColors;
  final IconData badgeIcon;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String? trailingBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(badgeIcon, size: 15, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      badgeLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (trailingBadge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          trailingBadge!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
