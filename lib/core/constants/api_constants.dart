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

  /// Chuẩn hóa URL ảnh/file từ BE (ví dụ MinIO trả về `http://localhost:9000/...`)
  /// sang đúng host của `API_BASE_URL` (như `10.0.2.2` trên máy ảo Android hoặc IP LAN).
  static String resolveMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return trimmed;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return trimmed;

    final isLoopback = uri.host == 'localhost' || uri.host == '127.0.0.1';
    if (!isLoopback) return trimmed;

    final apiUri = Uri.tryParse(socketOrigin);
    if (apiUri == null || apiUri.host.isEmpty) return trimmed;
    if (apiUri.host == 'localhost' || apiUri.host == '127.0.0.1') {
      return trimmed;
    }

    return uri.replace(host: apiUri.host).toString();
  }
}
