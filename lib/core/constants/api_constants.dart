/// Konstanta endpoint Open Source API eksternal (Nager.Date Public Holidays API).
abstract final class ApiConstants {
  static const String nagerDateBaseUrl = 'https://date.nager.at/api/v3';
  static const String indonesiaCountryCode = 'ID';
  static const Duration defaultTimeout = Duration(seconds: 10);

  static String publicHolidaysUrl(int year) =>
      '$nagerDateBaseUrl/PublicHolidays/$year/$indonesiaCountryCode';
}
