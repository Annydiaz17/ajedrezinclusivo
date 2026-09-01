import 'package:flutter/foundation.dart';

import 'welcome_store.dart';

class WelcomeController extends ChangeNotifier {
  WelcomeController({
    WelcomeStore? store,
    this.restoreOnStart = true,
    bool initialSeen = false,
    bool initialReady = false,
  })  : _store = store ?? MemoryWelcomeStore(seen: initialSeen),
        _seen = initialSeen,
        _ready = initialReady {
    if (restoreOnStart) {
      // ignore: discarded_futures
      load();
    }
  }

  factory WelcomeController.alreadySeen() {
    return WelcomeController(
      store: MemoryWelcomeStore(seen: true),
      restoreOnStart: false,
      initialSeen: true,
      initialReady: true,
    );
  }

  factory WelcomeController.firstLaunch() {
    return WelcomeController(
      store: MemoryWelcomeStore(),
      restoreOnStart: false,
      initialReady: true,
    );
  }

  final WelcomeStore _store;
  final bool restoreOnStart;

  bool _seen;
  bool _ready;

  bool get isReady => _ready;
  bool get hasSeenWelcome => _seen;
  bool get shouldShow => _ready && !_seen;

  Future<void> load() async {
    _seen = await _store.hasSeenWelcome();
    _ready = true;
    notifyListeners();
  }

  Future<void> complete() async {
    await _store.markSeen();
    _seen = true;
    notifyListeners();
  }
}
