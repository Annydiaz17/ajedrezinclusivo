import 'package:shared_preferences/shared_preferences.dart';

/// Almacén clave-valor para progreso educativo. Sin datos de autenticación.
abstract class LessonProgressStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);
}

/// Doble de prueba y fallback. No sobrevive a un proceso nuevo salvo que se
/// reutilice la misma instancia.
class MemoryLessonProgressStore implements LessonProgressStore {
  MemoryLessonProgressStore([Map<String, String>? seed])
      : _values = seed ?? <String, String>{};

  final Map<String, String> _values;

  Map<String, String> get values => Map.unmodifiable(_values);

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }
}

/// Persistencia en el dispositivo. No guarda tokens ni contraseñas.
class SharedPreferencesLessonProgressStore implements LessonProgressStore {
  SharedPreferencesLessonProgressStore({this._preferences});

  SharedPreferences? _preferences;

  Future<SharedPreferences> _ready() async {
    return _preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<String?> read(String key) async {
    final prefs = await _ready();
    return prefs.getString(key);
  }

  @override
  Future<void> write(String key, String value) async {
    final prefs = await _ready();
    await prefs.setString(key, value);
  }
}
