import 'package:flutter/material.dart';

import 'core/branding/app_brand.dart';
import 'core/accessibility/accessibility_controller.dart';
import 'core/accessibility/accessibility_scope.dart';
import 'core/accessibility/accessibility_settings.dart';
import 'core/navigation/app_routes.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_scope.dart';
import 'features/auth/services/auth_controller.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/services/memory_token_store.dart';
import 'features/auth/services/secure_token_store.dart';
import 'features/games/game_scope.dart';
import 'features/games/services/game_controller.dart';
import 'features/games/services/game_service.dart';
import 'features/learning/learning_scope.dart';
import 'features/learning/progress/lesson_progress_repository.dart';
import 'features/learning/progress/lesson_progress_store.dart';
import 'features/learning/services/learning_controller.dart';
import 'features/learning/services/learning_service.dart';
import 'features/statistics/services/statistics_controller.dart';
import 'features/statistics/services/statistics_service.dart';
import 'features/statistics/statistics_scope.dart';
import 'features/welcome/welcome_controller.dart';
import 'features/welcome/welcome_scope.dart';
import 'features/welcome/welcome_store.dart';

class AjedrezInclusivoApp extends StatefulWidget {
  const AjedrezInclusivoApp({
    super.key,
    this.controller,
    this.authController,
    this.learningController,
    this.statisticsController,
    this.welcomeController,
  });

  /// Permite inyectar el controlador en pruebas.
  final AccessibilityController? controller;

  /// Permite inyectar autenticación (tests y modo invitado).
  final AuthController? authController;

  /// Permite inyectar el catálogo educativo en pruebas.
  final LearningController? learningController;

  /// Permite inyectar estadísticas en pruebas.
  final StatisticsController? statisticsController;

  /// Permite inyectar la bienvenida de primera instalación en pruebas.
  final WelcomeController? welcomeController;

  @override
  State<AjedrezInclusivoApp> createState() => _AjedrezInclusivoAppState();
}

class _AjedrezInclusivoAppState extends State<AjedrezInclusivoApp> {
  late final AccessibilityController _controller =
      widget.controller ?? AccessibilityController();
  late final AuthController _auth;
  late final bool _ownsAuth;
  late final ApiClient _apiClient;
  late final GameController _games;
  late final LearningController _learning;
  late final bool _ownsLearning;
  late final StatisticsController _statistics;
  late final bool _ownsStatistics;
  late final WelcomeController _welcome;
  late final bool _ownsWelcome;
  AuthStatus? _lastAuthStatus;

  @override
  void initState() {
    super.initState();
    _ownsAuth = widget.authController == null;
    _ownsLearning = widget.learningController == null;
    _ownsStatistics = widget.statisticsController == null;
    _ownsWelcome = widget.welcomeController == null;
    _apiClient = ApiClient();
    _auth = widget.authController ??
        AuthController(
          service: AuthService(
            client: _apiClient,
            tokenStore: SecureTokenStore(),
          ),
        );
    _apiClient.onUnauthorized = _auth.handleUnauthorized;
    _games = GameController(
      service: GameService(_auth.service.client),
      auth: _auth,
    );
    _learning = widget.learningController ??
        LearningController(
          service: LearningService(_auth.service.client),
          auth: _auth,
          localProgress: LocalLessonProgressRepository(
            SharedPreferencesLessonProgressStore(),
          ),
        );
    _statistics = widget.statisticsController ??
        StatisticsController(
          service: StatisticsService(_auth.service.client),
          auth: _auth,
        );
    _welcome = widget.welcomeController ??
        (_ownsAuth
            ? WelcomeController(store: SharedPreferencesWelcomeStore())
            : WelcomeController.alreadySeen());
    _auth.addListener(_onAuthChanged);
    _lastAuthStatus = _auth.status;
  }

  void _onAuthChanged() {
    final status = _auth.status;
    if (status == AuthStatus.authenticated &&
        _lastAuthStatus != AuthStatus.authenticated) {
      _loadRemoteSettings();
    }
    _lastAuthStatus = status;
  }

  Future<void> _loadRemoteSettings() async {
    try {
      final settings = await _auth.service.getAccessibilitySettings();
      _controller.applyRemote(settings);
    } catch (_) {}
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _games.dispose();
    if (_ownsLearning) {
      _learning.dispose();
    }
    if (_ownsStatistics) {
      _statistics.dispose();
    }
    if (_ownsWelcome) {
      _welcome.dispose();
    }
    if (_ownsAuth) {
      _auth.dispose();
      _apiClient.close();
    }
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AccessibilityScope(
      controller: _controller,
      child: AuthScope(
        controller: _auth,
        child: GameScope(
          controller: _games,
          child: LearningScope(
            controller: _learning,
            child: StatisticsScope(
              controller: _statistics,
              child: WelcomeScope(
                controller: _welcome,
                child: ListenableBuilder(
                  listenable: Listenable.merge(
                    [
                      _controller,
                      _auth,
                      _games,
                      _learning,
                      _statistics,
                      _welcome,
                    ],
                  ),
                  builder: (context, _) {
                    final settings = _controller.settings;

                    return MaterialApp(
                      title: AppBrand.name,
                      debugShowCheckedModeBanner: false,
                      theme: AppTheme.fromSettings(settings),
                      builder: (context, child) {
                        final media = MediaQuery.of(context);
                        return MediaQuery(
                          data: media.copyWith(
                            textScaler: TextScaler.linear(
                              settings.textScale.factor,
                            ),
                          ),
                          child: child ?? const SizedBox.shrink(),
                        );
                      },
                      initialRoute: AppRoutes.home,
                      routes: AppRoutes.routes,
                      onGenerateRoute: AppRoutes.onGenerateRoute,
                      onUnknownRoute: AppRoutes.onUnknownRoute,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

AuthController guestAuthController() {
  return AuthController(
    service: AuthService(
      client: ApiClient(baseUrl: 'http://127.0.0.1:3001'),
      tokenStore: MemoryTokenStore(),
    ),
    restoreOnStart: false,
    initialStatus: AuthStatus.guest,
  );
}
