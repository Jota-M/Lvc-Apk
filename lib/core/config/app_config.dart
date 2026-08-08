class AppConfig {
  AppConfig._();

  /// Se pasa por --dart-define=API_BASE_URL=... al correr o compilar.
  /// Si no se pasa nada, cae a producción por default.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-highschool-5ujz.onrender.com',
  );
}