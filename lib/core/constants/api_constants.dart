import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  static const String _fallbackBaseUrl = 'http://10.0.2.2:8080/api';

  static String get baseUrl {
    final configured = dotenv.isInitialized
        ? dotenv.maybeGet('API_BASE_URL')?.trim()
        : null;
    if (configured != null && configured.isNotEmpty) {
      return configured.endsWith('/')
          ? configured.substring(0, configured.length - 1)
          : configured;
    }
    return _fallbackBaseUrl;
  }

  static String get socketOrigin => baseUrl.endsWith('/api')
      ? baseUrl.substring(0, baseUrl.length - 4)
      : baseUrl;
}
