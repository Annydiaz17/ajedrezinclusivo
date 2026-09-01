import 'package:shared_preferences/shared_preferences.dart';

/// Recuerda si ya se mostró la bienvenida de la primera instalación.
abstract class WelcomeStore {
  Future<bool> hasSeenWelcome();

  Future<void> markSeen();
}

class MemoryWelcomeStore implements WelcomeStore {
  MemoryWelcomeStore({bool seen = false}) : _seen = seen;

  bool _seen;

  @override
  Future<bool> hasSeenWelcome() async => _seen;

  @override
  Future<void> markSeen() async {
    _seen = true;
  }
}

class SharedPreferencesWelcomeStore implements WelcomeStore {
  SharedPreferencesWelcomeStore({this.preferences});

  static const key = 'welcome.seen';

  SharedPreferences? preferences;

  Future<SharedPreferences> _ready() async {
    return preferences ??= await SharedPreferences.getInstance();
  }

  @override
  Future<bool> hasSeenWelcome() async {
    final prefs = await _ready();
    return prefs.getBool(key) ?? false;
  }

  @override
  Future<void> markSeen() async {
    final prefs = await _ready();
    await prefs.setBool(key, true);
  }
}
