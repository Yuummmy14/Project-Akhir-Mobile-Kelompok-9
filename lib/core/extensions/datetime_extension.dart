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
    final local = toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${formatTanggal()}, $hour:$minute';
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
