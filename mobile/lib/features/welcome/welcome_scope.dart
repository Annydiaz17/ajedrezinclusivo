import 'package:flutter/material.dart';

import 'welcome_controller.dart';

class WelcomeScope extends InheritedNotifier<WelcomeController> {
  const WelcomeScope({
    super.key,
    required WelcomeController controller,
    required super.child,
  }) : super(notifier: controller);

  static WelcomeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WelcomeScope>();
    assert(scope != null, 'WelcomeScope no encontrado en el árbol.');
    return scope!.notifier!;
  }
}
