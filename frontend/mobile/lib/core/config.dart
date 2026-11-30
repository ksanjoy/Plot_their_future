/// Build-time configuration. Override with
/// `flutter run --dart-define=API_URL=https://api.example.com --dart-define=WEB_URL=https://example.com`.
class AppConfig {
  static const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://unsheathe-ludicrous-acquire.ngrok-free.dev');
  // static const String apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://192.168.1.37:5001');
  // static const String webUrl = String.fromEnvironment('WEB_URL', defaultValue: 'http://localhost:3000');

  static String get apiBase => '$apiUrl/api/v1';

  static String? resolveMediaUrl(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final trimmed = url.trim();
    final localMatch = RegExp(r'^https?://(localhost|127\.0\.0\.1)(:\d+)?').firstMatch(trimmed);
    if (localMatch != null) {
      return trimmed.replaceFirst(localMatch.group(0)!, apiUrl);
    }
    return trimmed;
  }
}
