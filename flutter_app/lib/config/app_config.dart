class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.137.4:3000/api',
  );

  static const String socketServerUrl = String.fromEnvironment(
    'SOCKET_SERVER_URL',
    defaultValue: 'http://192.168.137.4:3000',
  );
}
