/// API endpoint paths relative to [AppConfig.apiBaseUrl].
class ApiEndpoints {
  ApiEndpoints._();

  static const String devicesRegister = '/devices/register';
  static const String catalog = '/catalog';
  static const String downloadsRequest = '/downloads/request';
  static const String downloadsComplete = '/downloads/complete';
  static const String appLatest = '/app/latest';
  static const String health = '/health';
}
