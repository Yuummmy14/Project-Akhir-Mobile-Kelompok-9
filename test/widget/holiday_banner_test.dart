import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import 'package:unhaspace/core/exceptions/app_exception.dart';
import 'package:unhaspace/core/theme/app_theme.dart';
import 'package:unhaspace/models/holiday_model.dart';
import 'package:unhaspace/providers/holiday_provider.dart';
import 'package:unhaspace/services/holiday_api_service.dart';
import 'package:unhaspace/widgets/holiday_banner.dart';

class MockHolidayApiService extends Mock implements HolidayApiService {}

Widget _wrapBanner(HolidayProvider provider) {
  return ChangeNotifierProvider<HolidayProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: Padding(
          padding: EdgeInsets.all(16),
          child: HolidayBanner(),
        ),
      ),
    ),
  );
}

void main() {
  late MockHolidayApiService mockService;

  final sampleHolidays = [
    HolidayModel(
      date: DateTime(2026, 12, 25),
      localName: 'Hari Raya Natal',
      name: 'Christmas Day',
      countryCode: 'ID',
      types: const ['Public'],
    ),
    HolidayModel(
      date: DateTime(2027, 1, 1),
      localName: 'Tahun Baru 2027 Masehi',
      name: "New Year's Day",
      countryCode: 'ID',
      types: const ['Public'],
    ),
  ];

  setUp(() {
    mockService = MockHolidayApiService();
  });

  group('HolidayBanner Widget Tests', () {
    testWidgets(
        'menampilkan libur terdekat, tanggal terformat, dan modal sheet saat diketuk',
        (tester) async {
      when(() => mockService.fetchUpcomingHolidays())
          .thenAnswer((_) async => sampleHolidays);

      final provider = HolidayProvider(apiService: mockService);

      await tester.pumpWidget(_wrapBanner(provider));
      await tester.pumpAndSettle();

      expect(find.text('Libur Terdekat: Hari Raya Natal'), findsOneWidget);
      expect(find.textContaining('25 Des 2026'), findsOneWidget);

      await tester.tap(find.byKey(const Key('holiday_banner_card')));
      await tester.pumpAndSettle();

      expect(find.text('5 Hari Libur Nasional Terdekat'), findsOneWidget);
      expect(find.text('Tahun Baru 2027 Masehi'), findsOneWidget);
    });

    testWidgets('menampilkan fallback error dan tombol retry saat API gagal',
        (tester) async {
      when(() => mockService.fetchUpcomingHolidays()).thenThrow(
        const ApiException('Tidak dapat terhubung ke internet.'),
      );

      final provider = HolidayProvider(apiService: mockService);

      await tester.pumpWidget(_wrapBanner(provider));
      await tester.pumpAndSettle();

      expect(find.text('Tidak dapat terhubung ke internet.'), findsOneWidget);
      expect(
        find.byKey(const Key('holiday_banner_retry_button')),
        findsOneWidget,
      );
    });
  });
}
