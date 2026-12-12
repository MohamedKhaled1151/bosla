import 'app_environment.dart';

abstract final class AppConfig {
  static const String appName = 'Bosla';

  static const String appTagline = 'Plan Around Reality';

  static const String _environmentName = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static AppEnvironment get environment =>
      AppEnvironment.values.byName(_environmentName);

  static bool get isDevelopment => environment == AppEnvironment.development;

  static bool get isStaging => environment == AppEnvironment.staging;

  static bool get isProduction => environment == AppEnvironment.production;

  static const String _baseUrl = String.fromEnvironment('BASE_URL');

  static String get baseUrl {
    final url = _baseUrl.isNotEmpty
        ? _baseUrl
        : isDevelopment
        ? 'http://10.0.2.2:8000/api/v1'
        : '';

    final uri = Uri.tryParse(url);

    if (uri == null ||
        uri.host.isEmpty ||
        (!isDevelopment && uri.scheme != 'https') ||
        (isDevelopment && uri.scheme != 'http' && uri.scheme != 'https')) {
      throw StateError('Invalid backend URL');
    }

    return url;
  }

  static const Duration connectTimeout = Duration(seconds: 30);

  static const Duration receiveTimeout = Duration(seconds: 30);

  static const Duration sendTimeout = Duration(seconds: 30);
}
