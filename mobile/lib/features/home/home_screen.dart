import 'package:flutter/material.dart';

import '../../core/branding/app_brand.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/app_logo.dart';
import '../../shared/widgets/main_layout.dart';
import '../auth/auth_scope.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: AppBrand.name,
      showBackButton: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(child: AppLogo(size: 160)),
          const SizedBox(height: AppSpacing.lg),
          const PageTitle(AppBrand.name),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Juega, aprende y disfruta del ajedrez de forma accesible.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Acciones principales',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.play_arrow,
            label: 'Nueva partida',
            semanticHint: 'Abre la preparación de una nueva partida',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.newGame),
          ),
          const SizedBox(height: AppSpacing.md),
          const _GamesAccess(),
          const _StatisticsAccess(),
          AccessibleButton(
            icon: Icons.menu_book,
            label: 'Aprender ajedrez',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Abre el contenido de aprendizaje',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.learn),
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.settings,
            label: 'Configuración',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Abre la configuración de accesibilidad',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.settings),
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.help_outline,
            label: 'Ayuda',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Abre la ayuda de la aplicación',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.help),
          ),
          const SizedBox(height: AppSpacing.xl),
          const _SessionSection(),
          const SizedBox(height: AppSpacing.xxl),
          const _GuestPersistenceNote(),
        ],
      ),
    );
  }
}

class _GamesAccess extends StatelessWidget {
  const _GamesAccess();

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    if (!auth.isAuthenticated) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AccessibleButton(
        icon: Icons.history,
        label: 'Mis partidas',
        variant: AccessibleButtonVariant.secondary,
        semanticHint: 'Abre el listado de partidas guardadas',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.games),
      ),
    );
  }
}

class _StatisticsAccess extends StatelessWidget {
  const _StatisticsAccess();

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    if (!auth.isAuthenticated) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AccessibleButton(
        icon: Icons.bar_chart,
        label: 'Mis estadísticas',
        variant: AccessibleButtonVariant.secondary,
        semanticHint: 'Abre el resumen de tus partidas terminadas',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.statistics),
      ),
    );
  }
}

class _GuestPersistenceNote extends StatelessWidget {
  const _GuestPersistenceNote();

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (auth.isAuthenticated) {
      return AccessibleCard(
        semanticLabel:
            'Tus partidas se guardan en tu cuenta. El tablero, Stockfish, la voz y el entrenador siguen en el dispositivo.',
        child: Text(
          'Tus partidas se guardan en tu cuenta. El tablero, Stockfish, la voz '
          'y el entrenador siguen funcionando en el dispositivo.',
          style: textTheme.bodyMedium,
        ),
      );
    }
    return AccessibleCard(
      semanticLabel:
          'Las partidas se guardan cuando inicias sesión. Puedes jugar como invitado.',
      child: Text(
        'Las partidas se guardan cuando inicias sesión. Puedes jugar como '
        'invitado: el tablero, Stockfish, la voz y el entrenador están '
        'disponibles sin crear una cuenta.',
        style: textTheme.bodyMedium,
      ),
    );
  }
}

class _SessionSection extends StatelessWidget {
  const _SessionSection();

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final label = auth.isAuthenticated
        ? 'Sesión: ${auth.user?.displayName ?? auth.user?.email}'
        : 'Sesión: invitado';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.titleMedium),
        if (auth.errorMessage != null &&
            auth.errorMessage!.contains('caducado')) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            label: auth.errorMessage,
            child: Text(auth.errorMessage!, style: textTheme.bodyLarge),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (auth.isAuthenticated)
          AccessibleButton(
            icon: Icons.logout,
            label: 'Cerrar sesión',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Elimina la sesión y vuelve a la pantalla de acceso',
            onPressed: () => auth.logout(),
          )
        else
          AccessibleButton(
            icon: Icons.login,
            label: 'Iniciar sesión',
            variant: AccessibleButtonVariant.secondary,
            semanticHint: 'Volver a la pantalla de acceso',
            onPressed: () => auth.logout(),
          ),
      ],
    );
  }
}
