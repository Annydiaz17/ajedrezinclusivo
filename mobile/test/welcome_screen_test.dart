import 'package:ajedrez_inclusivo/app.dart';
import 'package:ajedrez_inclusivo/core/branding/app_brand.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/welcome/welcome_controller.dart';
import 'package:ajedrez_inclusivo/features/welcome/welcome_messages.dart';
import 'package:ajedrez_inclusivo/features/welcome/welcome_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  AuthController unauthenticated() {
    final auth = AuthController(
      service: AuthService(
        client: ApiClient(baseUrl: 'http://127.0.0.1:3001'),
        tokenStore: MemoryTokenStore(),
      ),
      restoreOnStart: false,
      initialStatus: AuthStatus.unauthenticated,
    );
    addTearDown(auth.dispose);
    return auth;
  }

  testWidgets('primera instalación muestra la bienvenida antes del login',
      (tester) async {
    final welcome = WelcomeController.firstLaunch();
    addTearDown(welcome.dispose);

    await tester.pumpWidget(
      AjedrezInclusivoApp(
        authController: unauthenticated(),
        welcomeController: welcome,
      ),
    );
    await tester.pump();

    expect(find.text(WelcomeMessages.title), findsWidgets);
    expect(find.text(WelcomeMessages.subtitle), findsOneWidget);
    expect(find.text(WelcomeMessages.start), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsNothing);
    expect(find.text('Continuar como invitado'), findsNothing);
  });

  testWidgets('Empezar cierra la bienvenida y lleva al acceso', (tester) async {
    final store = MemoryWelcomeStore();
    final welcome = WelcomeController(
      store: store,
      restoreOnStart: false,
      initialReady: true,
    );
    addTearDown(welcome.dispose);

    await tester.pumpWidget(
      AjedrezInclusivoApp(
        authController: unauthenticated(),
        welcomeController: welcome,
      ),
    );
    await tester.pump();

    await tester.tap(find.text(WelcomeMessages.start));
    await tester.pump();

    expect(welcome.hasSeenWelcome, isTrue);
    expect(await store.hasSeenWelcome(), isTrue);
    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text('Continuar como invitado'), findsOneWidget);
    expect(find.text(WelcomeMessages.start), findsNothing);
  });

  testWidgets('si ya se vio la bienvenida no vuelve a aparecer', (tester) async {
    final welcome = WelcomeController.alreadySeen();
    addTearDown(welcome.dispose);

    await tester.pumpWidget(
      AjedrezInclusivoApp(
        authController: unauthenticated(),
        welcomeController: welcome,
      ),
    );
    await tester.pump();

    expect(find.text(WelcomeMessages.start), findsNothing);
    expect(find.text('Iniciar sesión'), findsWidgets);
    expect(find.text(AppBrand.name), findsWidgets);
  });

  test('SharedPreferences recuerda que ya se vio la bienvenida', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SharedPreferencesWelcomeStore(
      preferences: await SharedPreferences.getInstance(),
    );
    expect(await first.hasSeenWelcome(), isFalse);

    await first.markSeen();
    expect(await first.hasSeenWelcome(), isTrue);

    final again = SharedPreferencesWelcomeStore(
      preferences: await SharedPreferences.getInstance(),
    );
    expect(await again.hasSeenWelcome(), isTrue);
  });
}
