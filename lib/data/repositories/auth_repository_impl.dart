import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final SupabaseClient _supabaseClient;

  AuthRepositoryImpl(this._supabaseClient);

  static const _redirectMovil = 'io.supabase.citapro://login-callback/';

  /// Tiempo máximo para completar el acceso en el navegador.
  static const _esperaGoogle = Duration(minutes: 3);

  /// Margen para recibir la sesión tras volver a la app; si no llega, se
  /// entiende que el usuario cerró el navegador.
  static const _margenAlVolver = Duration(seconds: 10);

  GoTrueClient get _auth => _supabaseClient.auth;

  @override
  Future<Map<String, dynamic>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) => _protegido(
    'login',
    'No pudimos iniciar sesión. Revisa tu conexión e inténtalo de nuevo.',
    () async {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = response.user;
      if (user == null) {
        throw const AuthFailure(
          'No pudimos iniciar sesión. Inténtalo otra vez.',
        );
      }
      return _cargarPerfil(user.id);
    },
  );

  @override
  Future<void> signUp({
    required String name,
    required String cedula,
    required String email,
    required String password,
    required String cellphone,
  }) => _protegido(
    'registro',
    'No pudimos crear tu cuenta. Revisa tu conexión e inténtalo de nuevo.',
    () async {
      // Un trigger de la base de datos crea la fila en `usuarios`.
      final response = await _auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name, 'cedula': cedula, 'cellphone': cellphone},
      );

      // Con la confirmación por correo activa, Supabase no da error si el
      // correo ya existe: devuelve un usuario sin identidades.
      if (response.session == null &&
          (response.user?.identities?.isEmpty ?? false)) {
        throw const AuthFailure(_correoRegistrado);
      }
    },
  );

  @override
  Future<Map<String, dynamic>?> signInWithGoogle() => _protegido(
    'google',
    'No pudimos conectar con Google. Revisa tu conexión e inténtalo de nuevo.',
    () async {
      final session = await _esperarSesionGoogle();
      return session == null ? null : _cargarPerfil(session.user.id);
    },
  );

  @override
  Future<void> enviarEnlaceRecuperacion(String email) => _protegido(
    'recuperación',
    'No pudimos enviar el enlace. Revisa tu conexión e inténtalo de nuevo.',
    () => _auth.resetPasswordForEmail(
      email,
      redirectTo: kIsWeb ? null : _redirectMovil,
    ),
  );

  @override
  Future<void> restablecerContrasena(String nueva) => _protegido(
    'cambio de contraseña',
    'No pudimos guardar la contraseña. Revisa tu conexión e inténtalo de nuevo.',
    () async {
      await _auth.updateUser(UserAttributes(password: nueva));
      // Quien tuviera la contraseña anterior también queda fuera.
      await _cerrarSesion(SignOutScope.global);
    },
  );

  @override
  Future<void> cancelarRecuperacion() => _cerrarSesion(SignOutScope.local);

  /// La sesión local se borra siempre, aunque falle el aviso al servidor.
  Future<void> _cerrarSesion(SignOutScope alcance) async {
    try {
      await _auth.signOut(scope: alcance);
    } catch (e) {
      debugPrint('Error al cerrar la sesión: ${e.runtimeType}');
    }
  }

  /// Abre Google y espera la sesión. Devuelve `null` si el usuario cancela.
  Future<Session?> _esperarSesionGoogle() async {
    final resultado = Completer<Session?>();
    var escuchando = false;
    var salioDeLaApp = false;
    Timer? margen;

    void completar(Session? session) {
      if (!resultado.isCompleted) resultado.complete(session);
    }

    final suscripcion = _auth.onAuthStateChange.listen(
      (estado) {
        if (escuchando &&
            estado.event == AuthChangeEvent.signedIn &&
            estado.session != null) {
          completar(estado.session);
        }
      },
      onError: (Object error, StackTrace stack) {
        if (escuchando && !resultado.isCompleted) {
          resultado.completeError(error, stack);
        }
      },
    );

    final cicloDeVida = AppLifecycleListener(
      onHide: () {
        salioDeLaApp = true;
        margen?.cancel();
      },
      onResume: () {
        if (!salioDeLaApp) return;
        margen?.cancel();
        margen = Timer(_margenAlVolver, () => completar(null));
      },
    );

    try {
      // onAuthStateChange repite todos los eventos anteriores al suscribirse.
      // Se dejan pasar para no confundir un acceso antiguo con el nuevo.
      await Future<void>.delayed(Duration.zero);
      escuchando = true;

      final respuesta = resultado.future.timeout(
        _esperaGoogle,
        onTimeout: () => throw const AuthFailure(
          'Google tardó demasiado en responder. Inténtalo de nuevo.',
        ),
      );
      // Evita un error sin capturar si falla antes del await de abajo.
      respuesta.ignore();

      final abierto = await _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? null : _redirectMovil,
        // El navegador externo permite detectar que el usuario vuelve sin
        // completar el acceso.
        authScreenLaunchMode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
      if (!abierto) {
        throw const AuthFailure(
          'No pudimos abrir Google. Revisa que tengas un navegador instalado.',
        );
      }

      return await respuesta;
    } finally {
      margen?.cancel();
      cicloDeVida.dispose();
      await suscripcion.cancel();
      completar(null);
    }
  }

  /// Carga el perfil del usuario ya autenticado. Si no se puede usar, cierra la
  /// sesión para que no quede abierta tras mostrar un error.
  Future<Map<String, dynamic>> _cargarPerfil(String authId) async {
    try {
      final perfil = await _supabaseClient
          .from('usuarios')
          .select()
          .eq('auth_id', authId)
          .limit(1)
          .maybeSingle();

      if (perfil == null) {
        throw const AuthFailure(
          'Tu cuenta no tiene un perfil en CitaPro. Contacta con soporte.',
        );
      }
      if (!const [null, 1, 2, 3].contains(perfil['id_rol'])) {
        throw const AuthFailure(
          'Tu cuenta no tiene permiso para entrar. Contacta con soporte.',
        );
      }
      return perfil;
    } catch (_) {
      await _cerrarSesion(SignOutScope.local);
      rethrow;
    }
  }

  /// Convierte cualquier error en [AuthFailure]. En consola solo se escriben el
  /// tipo y el código, nunca el mensaje, que puede llevar datos personales.
  Future<T> _protegido<T>(
    String operacion,
    String mensajeGenerico,
    Future<T> Function() accion,
  ) async {
    try {
      return await accion();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      debugPrint('Error de $operacion: ${e.runtimeType} (${e.code})');
      throw AuthFailure(_mensaje(e) ?? mensajeGenerico);
    } on PostgrestException catch (e) {
      debugPrint('Error de $operacion: PostgrestException (${e.code})');
      throw AuthFailure(mensajeGenerico);
    } catch (e) {
      debugPrint('Error de $operacion: ${e.runtimeType}');
      throw AuthFailure(mensajeGenerico);
    }
  }

  static const _correoRegistrado =
      'Este correo ya está registrado. Inicia sesión con él.';

  static String? _mensaje(AuthException e) => switch (e.code) {
    'invalid_credentials' => 'El correo o la contraseña no son correctos.',
    'email_not_confirmed' =>
      'Confirma tu correo con el enlace que te enviamos y vuelve a entrar.',
    'user_already_exists' || 'email_exists' => _correoRegistrado,
    'weak_password' => 'Elige una contraseña más larga o difícil de adivinar.',
    'email_address_invalid' || 'validation_failed' =>
      'Revisa el correo y los demás datos, e inténtalo de nuevo.',
    'over_request_rate_limit' || 'over_email_send_rate_limit' =>
      'Hiciste demasiados intentos. Espera unos minutos y prueba otra vez.',
    'same_password' => 'Elige una contraseña distinta de la anterior.',
    'session_expired' || 'session_not_found' || 'reauthentication_needed' =>
      'El enlace ya no es válido. Pide uno nuevo desde el inicio de sesión.',
    'user_banned' => 'Tu cuenta está suspendida. Contacta con soporte.',
    'signup_disabled' => 'Por ahora no se pueden crear cuentas nuevas.',
    'access_denied' => 'No diste permiso a Google. Inténtalo de nuevo.',
    'unexpected_failure' =>
      'El servicio no pudo completar la solicitud. Revisa tus datos e inténtalo de nuevo.',
    _ => null,
  };
}
