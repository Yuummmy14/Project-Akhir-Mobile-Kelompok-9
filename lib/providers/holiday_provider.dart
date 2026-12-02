import 'package:flutter/foundation.dart';

import '../core/exceptions/app_exception.dart';
import '../core/state/api_state.dart';
import '../models/holiday_model.dart';
import '../services/holiday_api_service.dart';

/// Provider state management untuk info hari libur nasional terdekat (`FR-13`).
class HolidayProvider extends ChangeNotifier {
  HolidayProvider({HolidayApiService? apiService})
      : _apiService = apiService ?? HolidayApiService();

  final HolidayApiService _apiService;

  ApiState<List<HolidayModel>> _state = const ApiState.initial();
  final Map<int, List<HolidayModel>> _holidaysByYear =
      <int, List<HolidayModel>>{};
  bool _isYearLoading = false;

  ApiState<List<HolidayModel>> get state => _state;

  bool get isYearLoading => _isYearLoading;

  List<HolidayModel> get upcomingHolidays =>
      _state.data ?? const <HolidayModel>[];

  HolidayModel? get nextHoliday =>
      upcomingHolidays.isEmpty ? null : upcomingHolidays.first;

  List<HolidayModel> holidaysForYear(int year) =>
      _holidaysByYear[year] ?? const <HolidayModel>[];

  /// Gabungan seluruh hari libur yang sudah dimuat (dari cache tahunan & upcoming).
  List<HolidayModel> get allLoadedHolidays {
    final seen = <String>{};
    final combined = <HolidayModel>[];

    for (final list in _holidaysByYear.values) {
      for (final holiday in list) {
        final key =
            '${holiday.date.year}-${holiday.date.month}-${holiday.date.day}-${holiday.localName}';
        if (seen.add(key)) {
          combined.add(holiday);
        }
      }
    }

    for (final holiday in upcomingHolidays) {
      final key =
          '${holiday.date.year}-${holiday.date.month}-${holiday.date.day}-${holiday.localName}';
      if (seen.add(key)) {
        combined.add(holiday);
      }
    }

    combined.sort((a, b) => a.date.compareTo(b.date));
    return combined;
  }

  /// Mengembalikan daftar hari libur nasional yang jatuh pada [date].
  List<HolidayModel> holidaysOnDate(DateTime date) {
    return allLoadedHolidays
        .where(
          (h) =>
              h.date.year == date.year &&
              h.date.month == date.month &&
              h.date.day == date.day,
        )
        .toList();
  }

  /// Mengembalikan hari libur nasional pertama pada [date], atau `null`.
  HolidayModel? holidayOnDate(DateTime date) {
    final matches = holidaysOnDate(date);
    return matches.isEmpty ? null : matches.first;
  }

  /// Memuat hari libur untuk tahun tertentu dan menyimpannya di cache.
  Future<void> loadHolidaysForYear(int year) async {
    if (_holidaysByYear.containsKey(year)) return;

    _isYearLoading = true;
    notifyListeners();

    try {
      final holidays = await _apiService.fetchHolidaysByYear(year);
      _holidaysByYear[year] = holidays;
    } catch (_) {
      // Gagal memuat kalender tahunan tidak menghentikan tampilan kalender.
    } finally {
      _isYearLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUpcomingHolidays() async {
    _state = ApiState.loading(_state.data);
    notifyListeners();

    try {
      final holidays = await _apiService.fetchUpcomingHolidays();
      _state = ApiState.success(holidays);
      notifyListeners();
    } on AppException catch (e) {
      _state = ApiState.error(e.message, _state.data);
      notifyListeners();
    } catch (e) {
      _state = ApiState.error('Gagal memuat hari libur: $e', _state.data);
      notifyListeners();
    }
  }
}
