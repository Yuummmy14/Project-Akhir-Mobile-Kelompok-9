/// Model data hari libur nasional Indonesia dari Nager.Date Public Holidays API.
class HolidayModel {
  const HolidayModel({
    required this.date,
    required this.localName,
    required this.name,
    required this.countryCode,
    required this.types,
  });

  final DateTime date;
  final String localName;
  final String name;
  final String countryCode;
  final List<String> types;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Selisih hari dari [reference] menuju tanggal hari libur (`0` jika hari ini).
  int daysUntilFrom(DateTime reference) {
    final start = _dateOnly(reference);
    final target = _dateOnly(date);
    return target.difference(start).inDays;
  }

  int get daysUntil => daysUntilFrom(DateTime.now());

  bool isTodayAt(DateTime reference) => daysUntilFrom(reference) == 0;

  bool get isToday => isTodayAt(DateTime.now());

  String countdownLabelAt(DateTime reference) {
    final days = daysUntilFrom(reference);
    if (days <= 0) return 'Hari ini';
    if (days == 1) return 'Besok';
    return '$days hari lagi';
  }

  String get countdownLabel => countdownLabelAt(DateTime.now());

  factory HolidayModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['date'] as String?;
    final parsedDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
    if (parsedDate == null) {
      throw const FormatException('Format tanggal hari libur tidak valid.');
    }

    final rawTypes = json['types'];
    final parsedTypes = rawTypes is List
        ? rawTypes.whereType<String>().toList()
        : const <String>[];

    return HolidayModel(
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      localName: (json['localName'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      countryCode: (json['countryCode'] as String?) ?? 'ID',
      types: parsedTypes,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HolidayModel &&
        other.date == date &&
        other.localName == localName &&
        other.name == name &&
        other.countryCode == countryCode;
  }

  @override
  int get hashCode => Object.hash(date, localName, name, countryCode);

  @override
  String toString() =>
      'HolidayModel(date: $date, localName: $localName, countryCode: $countryCode)';
}
