import 'package:flutter/material.dart';

import 'services/learning_controller.dart';

class LearningScope extends InheritedNotifier<LearningController> {
  const LearningScope({
    super.key,
    required LearningController controller,
    required super.child,
  }) : super(notifier: controller);

  static LearningController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LearningScope>();
    assert(scope != null, 'LearningScope no encontrado en el árbol.');
    return scope!.notifier!;
  }

  static LearningController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LearningScope>()?.notifier;
  }
}
