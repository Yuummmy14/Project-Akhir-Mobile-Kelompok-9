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

  ApiState<List<HolidayModel>> get state => _state;

  List<HolidayModel> get upcomingHolidays =>
      _state.data ?? const <HolidayModel>[];

  HolidayModel? get nextHoliday =>
      upcomingHolidays.isEmpty ? null : upcomingHolidays.first;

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
