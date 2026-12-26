import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/repositories/auth_repository_mock.dart';
import 'package:flutter_application_1/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/domain/usecases/auth/login_usecase.dart';
import 'package:flutter_application_1/domain/usecases/auth/login_with_google_usecase.dart';
import 'package:flutter_application_1/presentation/viewmodels/login_viewmodel.dart';
import 'package:flutter_application_1/presentation/views/login_view.dart';
import 'package:flutter_application_1/presentation/views/nueva_contrasena_view.dart';
import 'package:flutter_application_1/presentation/widgets/auth/recovery_link_handler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthState, AuthChangeEvent, AuthException;

class _RepoFalso extends AuthRepositoryMock {
  final llamadas = <String>[];
  AuthFailure? fallo;

  Future<void> _anotar(String llamada) async {
    llamadas.add(llamada);
    if (fallo case final f?) throw f;
  }

  @override
  Future<void> enviarEnlaceRecuperacion(String email) =>
      _anotar('enviar $email');
  @override
  Future<void> restablecerContrasena(String nueva) => _anotar('guardar $nueva');
  @override
  Future<void> cancelarRecuperacion() => _anotar('cancelar');
}

void main() {
  late _RepoFalso repo;
  late StreamController<AuthState> eventos;

  setUp(() {
    repo = _RepoFalso();
    eventos = StreamController<AuthState>();
  });

  Future<void> abrir(WidgetTester tester) async {
    // Teléfono pequeño con el texto al 200 %: también detecta desbordes.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final navegador = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthRepository>.value(value: repo),
          ChangeNotifierProvider(
            create: (_) => LoginViewModel(
              LoginUseCase(repo),
              LoginWithGoogleUseCase(repo),
            ),
          ),
        ],
        child: RecoveryLinkHandler(
          authChanges: eventos.stream,
          navigatorKey: navegador,
          child: MaterialApp(navigatorKey: navegador, home: const LoginView()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(texto));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('pide el enlace, limita el reenvío y vuelve al acceso', (
    tester,
  ) async {
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).first, ' ana@x.com ');
    await tocar(tester, '¿Olvidaste tu contraseña?');
    await tocar(tester, 'Enviar enlace');
    expect(repo.llamadas, ['enviar ana@x.com']);
    expect(find.text('Revisa tu correo'), findsOneWidget);
    expect(find.text('Enviar otra vez'), findsNothing);

    for (var i = 0; i < 61; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tocar(tester, 'Enviar otra vez');
    expect(repo.llamadas.length, 2);
    await tocar(tester, 'Volver a iniciar sesión');
    await tester.pumpAndSettle();
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('muestra el error si no se pudo enviar', (tester) async {
    repo.fallo = const AuthFailure('Sin conexión');
    await abrir(tester);
    await tester.enterText(find.byType(TextFormField).first, 'ana@x.com');
    await tocar(tester, '¿Olvidaste tu contraseña?');
    await tocar(tester, 'Enviar enlace');
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.text('Revisa tu correo'), findsNothing);
  });

  testWidgets('el enlace que inicia la app abre la pantalla y guarda', (
    tester,
  ) async {
    // Emitido antes de que exista el navegador.
    eventos.add(const AuthState(AuthChangeEvent.passwordRecovery, null));
    await abrir(tester);
    expect(find.byType(NuevaContrasenaView), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'secreta1');
    await tester.enterText(campos.at(1), 'otra');
    await tocar(tester, 'Guardar contraseña');
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(repo.llamadas, isEmpty);

    await tester.enterText(campos.at(1), 'secreta1');
    await tocar(tester, 'Guardar contraseña');
    await tester.pump(const Duration(seconds: 1));
    expect(repo.llamadas, ['guardar secreta1']);
    expect(find.byType(LoginView), findsOneWidget);
    expect(
      find.text('Contraseña cambiada. Entra con la nueva.'),
      findsOneWidget,
    );
  });

  testWidgets('cancelar cierra la sesión temporal', (tester) async {
    await abrir(tester);
    eventos.add(const AuthState(AuthChangeEvent.passwordRecovery, null));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cancelar'));
    await tester.pumpAndSettle();
    expect(repo.llamadas, ['cancelar']);
    expect(find.byType(LoginView), findsOneWidget);
  });

  testWidgets('avisa de un enlace vencido e ignora otros errores', (
    tester,
  ) async {
    await abrir(tester);
    eventos.addError(AuthException('sin red'));
    await tester.pump();
    expect(find.byType(SnackBar), findsNothing);
    eventos.addError(
      AuthException('x', statusCode: 'otp_expired', code: 'access_denied'),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('El enlace venció'), findsOneWidget);
  });
}
