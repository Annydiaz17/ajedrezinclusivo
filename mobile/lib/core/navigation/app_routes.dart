import 'package:flutter/material.dart';

import '../../features/auth/auth_gate.dart';
import '../../features/game/game_screen.dart';
import '../../features/games/game_detail_screen.dart';
import '../../features/games/games_list_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/learn/learn_screen.dart';
import '../../features/learning/lesson_screen.dart';
import '../../features/new_game/new_game_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/statistics/statistics_screen.dart';
import '../../models/game_setup.dart';

/// Rutas nombradas de la aplicación.
class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String newGame = '/partida/nueva';
  static const String game = '/partida';
  static const String games = '/partidas';
  static const String statistics = '/estadisticas';
  static const String learn = '/aprender';
  static const String settings = '/configuracion';
  static const String help = '/ayuda';

  static String gameDetail(String id) => '/partidas/$id';

  static String lesson(String id) => '/aprender/leccion/$id';

  static Map<String, WidgetBuilder> get routes => {
        home: (_) => const AuthGate(),
        newGame: (_) => const NewGameScreen(),
        game: (context) {
          final args = ModalRoute.of(context)?.settings.arguments;
          final setup = args is GameSetup ? args : GameSetup.defaults();
          return GameScreen(setup: setup);
        },
        games: (_) => const GamesListScreen(),
        statistics: (_) => const StatisticsScreen(),
        learn: (_) => const LearnScreen(),
        settings: (_) => const SettingsScreen(),
        help: (_) => const HelpScreen(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '';
    final gameMatch = RegExp(r'^/partidas/([^/]+)$').firstMatch(name);
    if (gameMatch != null) {
      return MaterialPageRoute<void>(
        builder: (_) => GameDetailScreen(gameId: gameMatch.group(1)!),
        settings: settings,
      );
    }
    final lessonMatch = RegExp(r'^/aprender/leccion/([^/]+)$').firstMatch(name);
    if (lessonMatch != null) {
      return MaterialPageRoute<void>(
        builder: (_) => LessonScreen(lessonId: lessonMatch.group(1)!),
        settings: settings,
      );
    }
    return null;
  }

  static Route<dynamic>? onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => const HomeScreen(),
      settings: settings,
    );
  }
}
