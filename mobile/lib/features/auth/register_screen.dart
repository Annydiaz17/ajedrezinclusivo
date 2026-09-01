import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/accessible_text_field.dart';
import '../../shared/widgets/main_layout.dart';
import 'auth_scope.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    final confirm = _confirm.text;

    if (name.length < 2) {
      setState(() => _localError = 'Escribe un nombre de al menos 2 caracteres.');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _localError = 'El correo electrónico no es válido.');
      return;
    }
    if (password.length < 8) {
      setState(() => _localError = 'La contraseña debe tener al menos 8 caracteres.');
      return;
    }
    if (password != confirm) {
      setState(() => _localError = 'Las contraseñas no coinciden.');
      return;
    }

    setState(() => _localError = null);
    final auth = AuthScope.of(context);
    final ok = await auth.register(
      email: email,
      password: password,
      displayName: name,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final error = _localError ?? auth.errorMessage;

    return MainLayout(
      title: 'Crear cuenta',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Crear cuenta'),
          const SizedBox(height: AppSpacing.xl),
          AccessibleTextField(
            controller: _name,
            label: 'Nombre',
            enabled: !auth.isBusy,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleTextField(
            controller: _email,
            label: 'Correo electrónico',
            enabled: !auth.isBusy,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleTextField(
            controller: _password,
            label: 'Contraseña',
            enabled: !auth.isBusy,
            obscureText: true,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleTextField(
            controller: _confirm,
            label: 'Confirmar contraseña',
            enabled: !auth.isBusy,
            obscureText: true,
            onSubmitted: (_) => _submit(),
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              label: error,
              child: Text(error, style: textTheme.bodyLarge),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          AccessibleButton(
            icon: Icons.person_add,
            label: 'Crear cuenta',
            onPressed: auth.isBusy ? null : () { _submit(); },
          ),
        ],
      ),
    );
  }
}
