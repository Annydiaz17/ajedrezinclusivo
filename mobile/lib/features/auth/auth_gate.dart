import 'package:flutter/material.dart';

import '../../core/branding/app_brand.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/main_layout.dart';
import '../home/home_screen.dart';
import '../welcome/welcome_messages.dart';
import '../welcome/welcome_scope.dart';
import '../welcome/welcome_screen.dart';
import 'auth_scope.dart';
import 'login_screen.dart';
import 'services/auth_controller.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final welcome = WelcomeScope.of(context);
    if (!welcome.isReady) {
      return MainLayout(
        title: AppBrand.name,
        showBackButton: false,
        body: Column(
          children: [
            const SizedBox(height: AppSpacing.xxl),
            Semantics(
              liveRegion: true,
              label: WelcomeMessages.preparing,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              WelcomeMessages.preparing,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      );
    }
    if (welcome.shouldShow) {
      return const WelcomeScreen();
    }

    final auth = AuthScope.of(context);
    switch (auth.status) {
      case AuthStatus.loading:
        return MainLayout(
          title: AppBrand.name,
          showBackButton: false,
          body: Column(
            children: [
              const SizedBox(height: AppSpacing.xxl),
              Semantics(
                liveRegion: true,
                label: 'Comprobando sesión',
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Comprobando sesión...',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        );
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.guest:
      case AuthStatus.authenticated:
        return const HomeScreen();
    }
  }
}
