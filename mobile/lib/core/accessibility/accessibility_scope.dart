import 'package:flutter/material.dart';

import 'accessibility_controller.dart';
import 'accessibility_settings.dart';

/// Expone [AccessibilityController] en el árbol de widgets.
class AccessibilityScope extends InheritedNotifier<AccessibilityController> {
  const AccessibilityScope({
    super.key,
    required AccessibilityController controller,
    required super.child,
  }) : super(notifier: controller);

  static AccessibilityController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AccessibilityScope>();
    assert(scope != null, 'AccessibilityScope no encontrado en el árbol.');
    return scope!.notifier!;
  }

  static AccessibilitySettings settingsOf(BuildContext context) {
    return of(context).settings;
  }
}
