import 'package:flutter/material.dart';

import 'services/statistics_controller.dart';

class StatisticsScope extends InheritedNotifier<StatisticsController> {
  const StatisticsScope({
    super.key,
    required StatisticsController controller,
    required super.child,
  }) : super(notifier: controller);

  static StatisticsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<StatisticsScope>();
    assert(scope != null, 'StatisticsScope no encontrado en el árbol.');
    return scope!.notifier!;
  }

  static StatisticsController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<StatisticsScope>()?.notifier;
  }
}
