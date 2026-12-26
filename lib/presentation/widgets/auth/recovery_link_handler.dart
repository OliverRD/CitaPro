import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_application_1/presentation/views/nueva_contrasena_view.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Abre [NuevaContrasenaView] cuando la app recibe el enlace de recuperación,
/// tanto si ya estaba abierta como si el enlace la inicia.
class RecoveryLinkHandler extends StatefulWidget {
  final Stream<AuthState> authChanges;
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const RecoveryLinkHandler({
    super.key,
    required this.authChanges,
    required this.navigatorKey,
    required this.child,
  });

  @override
  State<RecoveryLinkHandler> createState() => _RecoveryLinkHandlerState();
}

class _RecoveryLinkHandlerState extends State<RecoveryLinkHandler> {
  late final StreamSubscription<AuthState> _suscripcion;

  @override
  void initState() {
    super.initState();
    _suscripcion = widget.authChanges.listen((estado) {
      if (estado.event == AuthChangeEvent.passwordRecovery) {
        _conNavegador(_abrirNuevaContrasena);
      }
    }, onError: _alFallar);
  }

  void _alFallar(Object error) {
    if (error is! AuthException || !_esEnlaceNoValido(error)) return;
    _conNavegador(
      (navegador) => showAppSnack(
        navegador.context,
        'El enlace venció, ya se usó o se pidió desde otro dispositivo. '
        'Pide uno nuevo.',
        error: true,
      ),
    );
  }

  static bool _esEnlaceNoValido(AuthException e) {
    const codigos = {
      'otp_expired',
      'flow_state_expired',
      'flow_state_not_found',
      'bad_code_verifier',
    };
    // En los errores que vienen en la URL, Supabase deja el código concreto en
    // statusCode. Sin verificador, el enlace se pidió en otro dispositivo.
    return codigos.contains(e.code) ||
        codigos.contains(e.statusCode) ||
        e.message.startsWith('Code verifier could not be found');
  }

  void _abrirNuevaContrasena(NavigatorState navegador) {
    navegador.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const NuevaContrasenaView()),
      (_) => false,
    );
  }

  /// Si el enlace inicia la app, el navegador aún no existe: espera al primer
  /// fotograma.
  void _conNavegador(void Function(NavigatorState) accion) {
    final navegador = widget.navigatorKey.currentState;
    if (navegador != null) return accion(navegador);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navegador = widget.navigatorKey.currentState;
      if (mounted && navegador != null) accion(navegador);
    });
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
