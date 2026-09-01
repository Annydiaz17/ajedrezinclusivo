import 'package:flutter/material.dart';

import '../../core/branding/app_brand.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/accessible_text_field.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/main_layout.dart';
import 'auth_scope.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final auth = AuthScope.of(context);
    await auth.login(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: AppBrand.name,
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(child: AppLogo(size: 140)),
          const SizedBox(height: AppSpacing.lg),
          const PageTitle('Iniciar sesión'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'También puedes continuar como invitado y jugar sin cuenta.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xl),
          AccessibleTextField(
            controller: _email,
            label: 'Correo electrónico',
            hint: 'usuario@example.com',
            enabled: !auth.isBusy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleTextField(
            controller: _password,
            label: 'Contraseña',
            enabled: !auth.isBusy,
            obscureText: true,
            onSubmitted: (_) => _login(),
          ),
          if (auth.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              label: auth.errorMessage,
              child: Text(auth.errorMessage!, style: textTheme.bodyLarge),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          AccessibleButton(
            icon: Icons.login,
            label: 'Iniciar sesión',
            onPressed: auth.isBusy ? null : () { _login(); },
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.person_add,
            label: 'Crear cuenta',
            variant: AccessibleButtonVariant.secondary,
            onPressed: auth.isBusy
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RegisterScreen(),
                      ),
                    );
                  },
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.person_outline,
            label: 'Continuar como invitado',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Jugar sin crear una cuenta',
            onPressed: auth.isBusy ? null : auth.continueAsGuest,
          ),
        ],
      ),
    );
  }
}
