import 'package:flutter/material.dart';

import 'services/game_controller.dart';

class GameScope extends InheritedNotifier<GameController> {
  const GameScope({
    super.key,
    required GameController controller,
    required super.child,
  }) : super(notifier: controller);

  static GameController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GameScope>();
    assert(scope != null, 'GameScope no encontrado en el árbol.');
    return scope!.notifier!;
  }

  static GameController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<GameScope>()?.notifier;
  }
}
