import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/extensions/datetime_extension.dart';
import '../../core/theme/app_theme.dart';
import '../../models/holiday_model.dart';
import '../../models/post_model.dart';
import '../../providers/course_provider.dart';
import '../../providers/holiday_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/category_badge.dart';
import '../post/detail_post_screen.dart';

/// Layar Kalender Akademik gabungan: hari libur nasional + seluruh deadline/agenda.
class AcademicCalendarScreen extends StatefulWidget {
  const AcademicCalendarScreen({
    super.key,
    this.enrolledCourseIds = const <String>[],
  });

  final List<String> enrolledCourseIds;

  @override
  State<AcademicCalendarScreen> createState() => _AcademicCalendarScreenState();
}

class _AcademicCalendarScreenState extends State<AcademicCalendarScreen> {
  static const List<String> _monthNames = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _weekdayLabels = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  late bool _onlyMyCourses;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _onlyMyCourses = widget.enrolledCourseIds.isNotEmpty;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HolidayProvider>().loadHolidaysForYear(_focusedMonth.year);
    });
  }

  void _changeMonth(int delta) {
    final nextMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
    setState(() {
      _focusedMonth = nextMonth;
    });
    context.read<HolidayProvider>().loadHolidaysForYear(nextMonth.year);
  }

  void _jumpToToday() {
    final now = DateTime.now();
    final targetMonth = DateTime(now.year, now.month, 1);
    setState(() {
      _focusedMonth = targetMonth;
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
    context.read<HolidayProvider>().loadHolidaysForYear(targetMonth.year);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final holidayProvider = context.watch<HolidayProvider>();
    final courseProvider = context.watch<CourseProvider>();

    final allDeadlinePosts = postProvider.allPosts
        .where((post) => post.deadline != null)
        .where((post) {
          if (!_onlyMyCourses || widget.enrolledCourseIds.isEmpty) {
            return true;
          }
          return widget.enrolledCourseIds.contains(post.courseId);
        })
        .toList()
      ..sort((a, b) => a.deadline!.compareTo(b.deadline!));

    final selectedHolidays = holidayProvider.holidaysOnDate(_selectedDate);
    final selectedPosts = allDeadlinePosts
        .where((post) => _isSameDay(post.deadline!, _selectedDate))
        .toList();

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final upcomingDeadlines = allDeadlinePosts
        .where((post) => !post.deadline!.isBefore(todayStart))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.backgroundCream,
      appBar: AppBar(
        title: const Text('Kalender Akademik'),
        actions: [
          IconButton(
            key: const Key('calendar_today_button'),
            tooltip: 'Hari Ini',
            icon: const Icon(Icons.today_rounded),
            onPressed: _jumpToToday,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (widget.enrolledCourseIds.isNotEmpty) ...[
            _buildFilterBar(),
            const SizedBox(height: 12),
          ],
          _buildCalendarCard(
            context: context,
            holidayProvider: holidayProvider,
            deadlinePosts: allDeadlinePosts,
          ),
          const SizedBox(height: 16),
          _buildSelectedDateSection(
            context: context,
            selectedHolidays: selectedHolidays,
            selectedPosts: selectedPosts,
            courseProvider: courseProvider,
          ),
          const SizedBox(height: 20),
          _buildUpcomingDeadlinesSection(
            context: context,
            upcomingDeadlines: upcomingDeadlines,
            courseProvider: courseProvider,
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Row(
      children: [
        Expanded(
          child: _FilterPillButton(
            key: const Key('calendar_filter_my_courses'),
            label: 'Matkul Saya',
            isSelected: _onlyMyCourses,
            onTap: () => setState(() => _onlyMyCourses = true),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _FilterPillButton(
            key: const Key('calendar_filter_all'),
            label: 'Semua Info',
            isSelected: !_onlyMyCourses,
            onTap: () => setState(() => _onlyMyCourses = false),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarCard({
    required BuildContext context,
    required HolidayProvider holidayProvider,
    required List<PostModel> deadlinePosts,
  }) {
    final daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekdayOffset = _focusedMonth.weekday - 1; // Senin = 0
    final totalCells = firstWeekdayOffset + daysInMonth;
    final today = DateTime.now();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFEFE9E2)),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: const Key('calendar_prev_month'),
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                tooltip: 'Bulan Sebelumnya',
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    if (holidayProvider.isYearLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text(
                          'Memuat libur nasional...',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('calendar_next_month'),
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
                tooltip: 'Bulan Berikutnya',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdayLabels
                .map(
                  (label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: label == 'Min'
                              ? AppColors.errorRed
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: totalCells,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              if (index < firstWeekdayOffset) {
                return const SizedBox.shrink();
              }
              final day = index - firstWeekdayOffset + 1;
              final cellDate =
                  DateTime(_focusedMonth.year, _focusedMonth.month, day);
              final isSelected = _isSameDay(cellDate, _selectedDate);
              final isToday = _isSameDay(cellDate, today);
              final hasHoliday =
                  holidayProvider.holidaysOnDate(cellDate).isNotEmpty;
              final hasDeadline = deadlinePosts.any(
                (post) => _isSameDay(post.deadline!, cellDate),
              );

              return InkWell(
                key: Key('calendar_day_${cellDate.year}_${cellDate.month}_$day'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _selectedDate = cellDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primaryMaroon
                        : isToday
                            ? AppColors.primaryMaroon.withValues(alpha: 0.08)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: isToday && !isSelected
                        ? Border.all(
                            color: AppColors.primaryMaroon.withValues(alpha: 0.5),
                          )
                        : null,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : hasHoliday || cellDate.weekday == DateTime.sunday
                                  ? AppColors.errorRed
                                  : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (hasHoliday)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.errorRed,
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (hasDeadline)
                            Container(
                              width: 5,
                              height: 5,
                              margin: const EdgeInsets.symmetric(horizontal: 1.5),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFD54F)
                                    : AppColors.primaryMaroon,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          const Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            runSpacing: 6,
            children: [
              _LegendItem(color: AppColors.errorRed, label: 'Hari Libur'),
              _LegendItem(
                color: AppColors.primaryMaroon,
                label: 'Deadline / Agenda',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedDateSection({
    required BuildContext context,
    required List<HolidayModel> selectedHolidays,
    required List<PostModel> selectedPosts,
    required CourseProvider courseProvider,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Agenda • ${_selectedDate.formatTanggal()}',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 10),
        if (selectedHolidays.isEmpty && selectedPosts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Text(
              'Tidak ada hari libur atau deadline pada tanggal ini.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          )
        else ...[
          for (final holiday in selectedHolidays) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorRed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.errorRed.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.celebration_rounded,
                    color: AppColors.errorRed,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          holiday.localName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (holiday.name != holiday.localName)
                          Text(
                            holiday.name,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorRed.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Libur',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.errorRed,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          for (final post in selectedPosts)
            _DeadlineAgendaTile(
              post: post,
              courseName:
                  courseProvider.getCourseNameById(post.courseId) ?? post.courseId,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetailPostScreen(post: post),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildUpcomingDeadlinesSection({
    required BuildContext context,
    required List<PostModel> upcomingDeadlines,
    required CourseProvider courseProvider,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Semua Deadline Mendatang',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: 10),
        if (upcomingDeadlines.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: const Text(
              'Belum ada deadline mendatang.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          )
        else
          for (final post in upcomingDeadlines)
            _DeadlineAgendaTile(
              post: post,
              courseName:
                  courseProvider.getCourseNameById(post.courseId) ?? post.courseId,
              showDate: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DetailPostScreen(post: post),
                ),
              ),
            ),
      ],
    );
  }
}

class _FilterPillButton extends StatelessWidget {
  const _FilterPillButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryMaroon : AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primaryMaroon : AppColors.borderLight,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _DeadlineAgendaTile extends StatelessWidget {
  const _DeadlineAgendaTile({
    required this.post,
    required this.courseName,
    required this.onTap,
    this.showDate = false,
  });

  final PostModel post;
  final String courseName;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final deadline = post.deadline!;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: AppColors.surfaceWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.borderLight),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CategoryBadge(category: post.category, compact: true),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            courseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryMaroon,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      post.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      showDate
                          ? '${deadline.formatTanggalLengkap()} • ${deadline.deadlineCountdown()}'
                          : 'Pukul ${deadline.formatJam()} • ${deadline.deadlineCountdown()}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryMaroon.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  deadline.formatJam(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryMaroon,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
