import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/main_layout.dart';
import 'welcome_messages.dart';
import 'welcome_scope.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final welcome = WelcomeScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: WelcomeMessages.title,
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(child: AppLogo(size: 180)),
          const SizedBox(height: AppSpacing.xl),
          const PageTitle(WelcomeMessages.title),
          const SizedBox(height: AppSpacing.lg),
          Text(
            WelcomeMessages.subtitle,
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xxl),
          AccessibleButton(
            icon: Icons.waving_hand,
            label: WelcomeMessages.start,
            semanticHint: WelcomeMessages.startHint,
            onPressed: welcome.complete,
          ),
        ],
      ),
    );
  }
}
