/// Extension Methods pada [String] untuk helper pemformatan teks UI.
extension StringExtension on String {
  String capitalize() {
    final trimmed = trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length == 1) return trimmed.toUpperCase();
    return '${trimmed[0].toUpperCase()}${trimmed.substring(1)}';
  }

  String truncate(int maxLength, {String ellipsis = '...'}) {
    if (maxLength <= 0) return '';
    final cleaned = trim();
    if (cleaned.length <= maxLength) return cleaned;
    return '${cleaned.substring(0, maxLength).trimRight()}$ellipsis';
  }

  bool get isBlank => trim().isEmpty;
}
