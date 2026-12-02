/// Extension Methods pada [DateTime] untuk pemformatan tanggal Indonesia
/// dan waktu relatif pada feed (konsep Advance Dart: Extension Methods).
extension DateTimeExtension on DateTime {
  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Mengembalikan tanggal dalam format ringkas Indonesia, mis. `12 Des 2026`.
  String formatTanggal() {
    final local = toLocal();
    final monthName = _shortMonths[local.month - 1];
    return '${local.day} $monthName ${local.year}';
  }

  /// Mengembalikan tanggal dan jam, mis. `12 Des 2026, 14:30`.
  String formatTanggalLengkap() {
    return '${formatTanggal()}, ${formatJam()}';
  }

  /// Mengembalikan jam dalam format 24 jam, mis. `14:30`.
  String formatJam() {
    final local = toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Mengecek apakah tanggal (tahun, bulan, hari) sama dengan [other].
  bool isSameDate(DateTime other) {
    final a = toLocal();
    final b = other.toLocal();
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Mengembalikan label sisa waktu menuju deadline, mis. `Besok`, `3 hari lagi`, `Hari ini`.
  String deadlineCountdown({DateTime? now}) {
    final reference = (now ?? DateTime.now()).toLocal();
    final target = toLocal();
    final refDate = DateTime(reference.year, reference.month, reference.day);
    final targetDate = DateTime(target.year, target.month, target.day);
    final dayDiff = targetDate.difference(refDate).inDays;

    if (dayDiff < 0) return 'Sudah lewat';
    if (dayDiff == 0) {
      if (target.isBefore(reference)) return 'Lewat hari ini';
      return 'Hari ini';
    }
    if (dayDiff == 1) return 'Besok';
    return '$dayDiff hari lagi';
  }

  /// Mengembalikan waktu relatif dalam Bahasa Indonesia, mis. `5 menit lalu`.
  String timeAgo({DateTime? now}) {
    final reference = (now ?? DateTime.now()).toLocal();
    final target = toLocal();
    final diff = reference.difference(target);

    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Baru saja';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    }
    return formatTanggal();
  }
}
