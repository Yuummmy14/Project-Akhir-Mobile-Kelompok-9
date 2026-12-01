import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';
import '../core/exceptions/app_exception.dart';
import '../models/holiday_model.dart';

/// Layanan REST API publik Nager.Date untuk mengambil hari libur nasional Indonesia (`FR-13`).
class HolidayApiService {
  HolidayApiService({
    http.Client? client,
    DateTime Function()? nowProvider,
  })  : _client = client ?? http.Client(),
        _nowProvider = nowProvider ?? DateTime.now;

  final http.Client _client;
  final DateTime Function() _nowProvider;

  /// Mengambil seluruh hari libur nasional Indonesia untuk [year] tertentu.
  Future<List<HolidayModel>> fetchHolidaysByYear(int year) async {
    final uri = Uri.parse(ApiConstants.publicHolidaysUrl(year));

    try {
      final response =
          await _client.get(uri).timeout(ApiConstants.defaultTimeout);

      if (response.statusCode != 200) {
        throw ApiException.fromStatusCode(response.statusCode);
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const ApiException(
          'Format respons data hari libur tidak valid.',
          code: 'invalid-format',
        );
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(HolidayModel.fromJson)
          .toList();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server hari libur habis waktu.',
        code: 'timeout',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke internet untuk memuat info hari libur.',
        code: 'no-internet',
      );
    } on FormatException {
      throw const ApiException(
        'Gagal memproses data hari libur dari server.',
        code: 'parse-error',
      );
    } catch (e) {
      throw ApiException('Gagal memuat info hari libur: $e');
    }
  }

  /// Mengambil daftar hari libur mulai hari ini ke depan, terurut paling dekat.
  /// Jika seluruh libur di tahun berjalan sudah lewat, otomatis memanggil `year + 1`.
  Future<List<HolidayModel>> fetchUpcomingHolidays() async {
    final now = _nowProvider();
    final today = DateTime(now.year, now.month, now.day);

    final currentYearHolidays = await fetchHolidaysByYear(today.year);
    final upcoming = _filterAndSortUpcoming(currentYearHolidays, today);

    if (upcoming.isNotEmpty) {
      return upcoming;
    }

    final nextYearHolidays = await fetchHolidaysByYear(today.year + 1);
    return _filterAndSortUpcoming(nextYearHolidays, today);
  }

  List<HolidayModel> _filterAndSortUpcoming(
    List<HolidayModel> holidays,
    DateTime today,
  ) {
    final filtered = holidays
        .where((holiday) => holiday.daysUntilFrom(today) >= 0)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return filtered;
  }
}
