import 'dart:io';

/// Configuración centralizada de la URL del backend.
///
/// Override en build/run:
/// `flutter run --dart-define=API_URL=http://192.168.1.10:3001`
class ApiConfig {
  ApiConfig._();

  static const String _fromDefine = String.fromEnvironment('API_URL');

  /// Puerto por defecto del API Express.
  static const int defaultPort = 3001;

  static String get baseUrl {
    if (_fromDefine.isNotEmpty) {
      return _stripTrailingSlash(_fromDefine);
    }

    // Emulador Android: 10.0.2.2 apunta al localhost de la máquina anfitriona.
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:$defaultPort';
    }

    // iOS Simulator / desktop.
    return 'http://localhost:$defaultPort';
  }

  static String _stripTrailingSlash(String url) {
    if (url.endsWith('/')) {
      return url.substring(0, url.length - 1);
    }
    return url;
  }
}
