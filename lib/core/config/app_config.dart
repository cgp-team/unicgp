enum AppEnvironment { development, staging, production }

class AppConfig {
  const AppConfig({required this.environment, required this.apiBaseUrl});

  final AppEnvironment environment;
  final String apiBaseUrl;

  static const _environmentName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );
  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

  factory AppConfig.fromEnvironment() {
    final environment = AppEnvironment.values.firstWhere(
      (value) => value.name == _environmentName,
      orElse: () => AppEnvironment.development,
    );
    final fallback = environment == AppEnvironment.development
        ? 'http://1.15.29.107/api'
        : 'https://api.qwer2333.com/api';
    final baseUrl = (_configuredBaseUrl.isEmpty ? fallback : _configuredBaseUrl)
        .replaceFirst(RegExp(r'/$'), '');
    if (environment == AppEnvironment.production &&
        !baseUrl.startsWith('https://')) {
      throw const FormatException('生产环境必须使用 HTTPS API 地址');
    }
    return AppConfig(environment: environment, apiBaseUrl: baseUrl);
  }
}
