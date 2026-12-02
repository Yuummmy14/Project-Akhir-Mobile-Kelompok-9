import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';

import 'package:unhaspace/core/constants/api_constants.dart';
import 'package:unhaspace/models/holiday_model.dart';
import 'package:unhaspace/providers/holiday_provider.dart';
import 'package:unhaspace/services/holiday_api_service.dart';

class MockHttpClient extends Mock implements http.Client {}

void main() {
  setUpAll(() {
    registerFallbackValue(Uri.parse('https://date.nager.at/api/v3'));
  });

  group('ApiConstants & HolidayModel', () {
    test('publicHolidaysUrl membentuk endpoint Nager.Date Indonesia', () {
      expect(
        ApiConstants.publicHolidaysUrl(2026),
        'https://date.nager.at/api/v3/PublicHolidays/2026/ID',
      );
    });

    test('fromJson, daysUntilFrom, isTodayAt, dan countdownLabelAt bekerja akurat',
        () {
      final holiday = HolidayModel.fromJson({
        'date': '2026-12-25',
        'localName': 'Hari Raya Natal',
        'name': 'Christmas Day',
        'countryCode': 'ID',
        'types': ['Public'],
      });

      expect(holiday.date, DateTime(2026, 12, 25));
      expect(holiday.localName, 'Hari Raya Natal');
      expect(holiday.countryCode, 'ID');
      expect(holiday.types, ['Public']);

      expect(holiday.daysUntilFrom(DateTime(2026, 12, 25)), 0);
      expect(holiday.isTodayAt(DateTime(2026, 12, 25)), isTrue);
      expect(holiday.countdownLabelAt(DateTime(2026, 12, 25)), 'Hari ini');

      expect(holiday.daysUntilFrom(DateTime(2026, 12, 24)), 1);
      expect(holiday.countdownLabelAt(DateTime(2026, 12, 24)), 'Besok');

      expect(holiday.daysUntilFrom(DateTime(2026, 12, 1)), 24);
      expect(holiday.countdownLabelAt(DateTime(2026, 12, 1)), '24 hari lagi');
    });
  });

  group('HolidayApiService & HolidayProvider', () {
    late MockHttpClient mockClient;

    setUp(() {
      mockClient = MockHttpClient();
    });

    test('fetchUpcomingHolidays menyaring libur lewat dan mengurutkan terdekat',
        () async {
      final body = jsonEncode([
        {
          'date': '2026-08-17',
          'localName': 'Hari Kemerdekaan RI',
          'name': 'Independence Day',
          'countryCode': 'ID',
          'types': ['Public'],
        },
        {
          'date': '2026-12-25',
          'localName': 'Hari Raya Natal',
          'name': 'Christmas Day',
          'countryCode': 'ID',
          'types': ['Public'],
        },
      ]);

      when(
        () => mockClient.get(
          Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2026/ID'),
        ),
      ).thenAnswer((_) async => http.Response(body, 200));

      final service = HolidayApiService(
        client: mockClient,
        nowProvider: () => DateTime(2026, 12, 1),
      );

      final result = await service.fetchUpcomingHolidays();
      expect(result.length, 1);
      expect(result.first.localName, 'Hari Raya Natal');
    });

    test('fetchUpcomingHolidays otomatis fallback ke year + 1 jika tahun berjalan sudah habis',
        () async {
      final body2026 = jsonEncode([
        {
          'date': '2026-12-25',
          'localName': 'Hari Raya Natal',
          'name': 'Christmas Day',
          'countryCode': 'ID',
          'types': ['Public'],
        },
      ]);
      final body2027 = jsonEncode([
        {
          'date': '2027-01-01',
          'localName': 'Tahun Baru 2027 Masehi',
          'name': "New Year's Day",
          'countryCode': 'ID',
          'types': ['Public'],
        },
      ]);

      when(
        () => mockClient.get(
          Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2026/ID'),
        ),
      ).thenAnswer((_) async => http.Response(body2026, 200));

      when(
        () => mockClient.get(
          Uri.parse('https://date.nager.at/api/v3/PublicHolidays/2027/ID'),
        ),
      ).thenAnswer((_) async => http.Response(body2027, 200));

      final service = HolidayApiService(
        client: mockClient,
        nowProvider: () => DateTime(2026, 12, 28),
      );

      final result = await service.fetchUpcomingHolidays();
      expect(result.length, 1);
      expect(result.first.localName, 'Tahun Baru 2027 Masehi');
      expect(result.first.date, DateTime(2027, 1, 1));
    });

    test('HolidayProvider menangani sukses dan ApiException dengan aman',
        () async {
      when(() => mockClient.get(any()))
          .thenAnswer((_) async => http.Response('Server error', 500));

      final service = HolidayApiService(
        client: mockClient,
        nowProvider: () => DateTime(2026, 12, 1),
      );
      final provider = HolidayProvider(apiService: service);

      await provider.loadUpcomingHolidays();
      expect(provider.state.hasError, isTrue);
      expect(provider.nextHoliday, isNull);
    });

    test('loadHolidaysForYear mengisi cache tahunan dan mendukung lookup tanggal',
        () async {
      const jsonBody = '''
[
  {"date": "2026-12-25", "localName": "Hari Raya Natal", "name": "Christmas Day", "countryCode": "ID", "types": ["Public"]},
  {"date": "2026-08-17", "localName": "Hari Kemerdekaan RI", "name": "Independence Day", "countryCode": "ID", "types": ["Public"]}
]
''';
      when(() => mockClient.get(any()))
          .thenAnswer((_) async => http.Response(jsonBody, 200));

      final service = HolidayApiService(
        client: mockClient,
        nowProvider: () => DateTime(2026, 12, 1),
      );
      final provider = HolidayProvider(apiService: service);

      await provider.loadHolidaysForYear(2026);
      expect(provider.holidaysForYear(2026).length, 2);
      expect(
        provider.holidayOnDate(DateTime(2026, 12, 25))?.localName,
        'Hari Raya Natal',
      );
      expect(provider.holidayOnDate(DateTime(2026, 12, 24)), isNull);

      // Panggil kedua kali untuk tahun sama harus menggunakan cache (tidak fetch ulang)
      await provider.loadHolidaysForYear(2026);
      verify(() => mockClient.get(any())).called(1);
    });
  });
}
