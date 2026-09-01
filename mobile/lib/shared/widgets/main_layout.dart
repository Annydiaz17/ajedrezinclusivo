import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import 'accessible_button.dart';

/// Contenedor de página con márgenes y ancho máximo adaptables.
class PageContainer extends StatelessWidget {
  const PageContainer({
    super.key,
    required this.child,
    this.scrollable = true,
  });

  final Widget child;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.pageHorizontal,
            vertical: AppSpacing.pageVertical,
          ),
          child: child,
        ),
      ),
    );

    if (!scrollable) {
      return content;
    }

    return SingleChildScrollView(child: content);
  }
}

/// Layout principal con AppBar y soporte de volver.
class MainLayout extends StatelessWidget {
  const MainLayout({
    super.key,
    required this.body,
    required this.title,
    this.showBackButton,
    this.actions,
    this.scrollable = true,
  });

  final Widget body;
  final String title;
  final bool? showBackButton;
  final List<Widget>? actions;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canPop = Navigator.of(context).canPop();
    final shouldShowBack = showBackButton ?? canPop;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: shouldShowBack
            ? AccessibleIconButton(
                icon: Icons.arrow_back,
                tooltip: 'Volver',
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: Text(title),
        actions: actions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: palette.border),
        ),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.backgroundTop,
              palette.backgroundBottom,
            ],
          ),
        ),
        child: SafeArea(
          child: PageContainer(scrollable: scrollable, child: body),
        ),
      ),
    );
  }
}
