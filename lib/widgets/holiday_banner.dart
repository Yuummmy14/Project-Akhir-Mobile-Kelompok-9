import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/extensions/datetime_extension.dart';
import '../core/theme/app_theme.dart';
import '../models/holiday_model.dart';
import '../providers/holiday_provider.dart';

/// Banner ringkas info hari libur nasional terdekat di bagian atas `HomeScreen` (`FR-13`).
class HolidayBanner extends StatefulWidget {
  const HolidayBanner({super.key});

  @override
  State<HolidayBanner> createState() => _HolidayBannerState();
}

class _HolidayBannerState extends State<HolidayBanner> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<HolidayProvider>();
      if (provider.state.isInitial) {
        provider.loadUpcomingHolidays();
      }
    });
  }

  void _showUpcomingSheet(
    BuildContext context,
    List<HolidayModel> holidays,
  ) {
    final previewList = holidays.take(5).toList();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.primaryMaroon,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '5 Hari Libur Nasional Terdekat',
                      style: Theme.of(sheetContext).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...previewList.map(
                  (holiday) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryMaroon.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${holiday.date.day}',
                        style: const TextStyle(
                          color: AppColors.primaryMaroon,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    title: Text(
                      holiday.localName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(holiday.date.formatTanggal()),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundCream,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Text(
                        holiday.countdownLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryMaroon,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HolidayProvider>();
    final state = provider.state;
    final nextHoliday = provider.nextHoliday;

    if (state.isLoading && nextHoliday == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryMaroon,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.backgroundCream,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'Memuat info hari libur nasional...',
              style: TextStyle(
                color: AppColors.surfaceWhite,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (state.hasError && nextHoliday == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceWhite,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.event_busy_rounded,
              color: AppColors.textSecondary,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                state.errorMessage ?? 'Info hari libur tidak tersedia.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            IconButton(
              key: const Key('holiday_banner_retry_button'),
              tooltip: 'Muat ulang info libur',
              onPressed: provider.loadUpcomingHolidays,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.primaryMaroon,
              ),
            ),
          ],
        ),
      );
    }

    if (nextHoliday == null) {
      return const SizedBox.shrink();
    }

    return Material(
      color: AppColors.primaryMaroon,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('holiday_banner_card'),
        onTap: () => _showUpcomingSheet(context, provider.upcomingHolidays),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceWhite.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.event_note_rounded,
                  color: AppColors.surfaceWhite,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Libur Terdekat: ${nextHoliday.localName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surfaceWhite,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${nextHoliday.date.formatTanggal()} • Ketuk untuk lihat daftar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.backgroundCream,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.backgroundCream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  nextHoliday.countdownLabel,
                  style: const TextStyle(
                    color: AppColors.primaryMaroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
