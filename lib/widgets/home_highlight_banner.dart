import 'package:flutter/material.dart';

import '../core/enums/post_category.dart';
import '../core/extensions/datetime_extension.dart';
import '../core/theme/app_theme.dart';
import '../models/post_model.dart';

/// Smart Banner Carousel 3-slide bergaya Luminous Featured Card di bagian atas Beranda:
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
          height: 152,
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
        const SizedBox(height: 10),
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
                    width: active ? 20 : 6,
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
                  icon: const Icon(Icons.calendar_month_rounded, size: 15),
                  label: const Text(
                    'Kalender Akademik',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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

    return _LuminousBannerCard(
      key: const Key('banner_slide_deadline'),
      gradientColors: const [
        Color(0xFFFFFFFF),
        Color(0xFFFCEEEB),
        Color(0xFFF2EDF6),
      ],
      badgeIcon: Icons.alarm_rounded,
      badgeLabel: 'Deadline Terdekat',
      trailingBadge: post?.deadline?.deadlineCountdown(now: now),
      title: post?.title ?? 'Tidak ada deadline mendesak',
      subtitle: post != null
          ? '$courseName • ${post.deadline!.formatTanggalLengkap()}'
          : 'Semua tugas & jadwalmu aman untuk saat ini.',
      ctaLabel: post != null ? 'Lihat Detail' : 'Buka Kalender',
      onTap: post != null && widget.onPostTap != null
          ? () => widget.onPostTap!(post)
          : widget.onOpenCalendar,
    );
  }

  Widget _buildAnnouncementSlide(BuildContext context, PostModel? post) {
    final courseName = post == null
        ? ''
        : (widget.courseNameResolver?.call(post.courseId) ?? post.courseId);

    return _LuminousBannerCard(
      key: const Key('banner_slide_announcement'),
      gradientColors: const [
        Color(0xFFFFFFFF),
        Color(0xFFF3EEF8),
        Color(0xFFFCEEEB),
      ],
      badgeIcon: Icons.campaign_rounded,
      badgeLabel: 'Pengumuman Terbaru',
      trailingBadge: post?.createdAt.timeAgo(),
      title: post?.title ?? 'Belum ada pengumuman terbaru',
      subtitle: post != null
          ? '$courseName • ${post.description}'
          : 'Info pengumuman penting akan tampil di sini.',
      ctaLabel: post != null ? 'Baca Info' : null,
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

    return _LuminousBannerCard(
      key: const Key('banner_slide_holiday'),
      gradientColors: const [
        Color(0xFFFFFFFF),
        Color(0xFFFDF0E8),
        Color(0xFFFCEEEB),
      ],
      badgeIcon: Icons.celebration_rounded,
      badgeLabel: 'Hari Libur Nasional',
      title: 'Cek Kalender Akademik',
      subtitle: 'Lihat jadwal hari libur nasional & seluruh tenggat kuliah.',
      ctaLabel: 'Lihat Kalender',
      onTap: widget.onOpenCalendar,
    );
  }
}

class _LuminousBannerCard extends StatelessWidget {
  const _LuminousBannerCard({
    super.key,
    required this.gradientColors,
    required this.badgeIcon,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    this.trailingBadge,
    this.ctaLabel,
    this.onTap,
  });

  final List<Color> gradientColors;
  final IconData badgeIcon;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final String? trailingBadge;
  final String? ctaLabel;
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.sunriseBlush.withValues(alpha: 0.45),
        ),
        boxShadow: AppColors.featuredShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blushTint.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            badgeIcon,
                            size: 13,
                            color: AppColors.primaryMaroon,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            badgeLabel,
                            style: const TextStyle(
                              color: AppColors.primaryMaroon,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (trailingBadge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceWhite.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.borderLight),
                        ),
                        child: Text(
                          trailingBadge!,
                          style: const TextStyle(
                            color: AppColors.primaryMaroon,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                if (ctaLabel != null && onTap != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMaroon,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ctaLabel!,
                          style: const TextStyle(
                            color: AppColors.surfaceWhite,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 12,
                          color: AppColors.surfaceWhite,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
