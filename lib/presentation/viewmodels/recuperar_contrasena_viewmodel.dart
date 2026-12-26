import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/domain/repositories/auth_repository.dart';

/// Pide el enlace de recuperación y guarda la contraseña nueva.
class RecuperarContrasenaViewModel extends ChangeNotifier {
  /// Supabase solo permite un correo por minuto a la misma dirección.
  static const esperaReenvio = 60;

  final AuthRepository _repository;

  RecuperarContrasenaViewModel(this._repository);

  bool _disposed = false;
  Timer? _timer;

  bool isLoading = false;
  String errorMessage = '';

  /// Correo al que se envió el último enlace; null si aún no se ha pedido.
  String? correoEnviado;
  int segundosParaReenviar = 0;

  Future<bool> enviarEnlace(String correo) async {
    if (segundosParaReenviar > 0) return false;
    final destino = correo.trim();
    final enviado = await _ejecutar(
      () => _repository.enviarEnlaceRecuperacion(destino),
    );
    if (enviado && !_disposed) {
      correoEnviado = destino;
      _iniciarEspera();
      notifyListeners();
    }
    return enviado;
  }

  Future<bool> guardarContrasena(String nueva) =>
      _ejecutar(() => _repository.restablecerContrasena(nueva));

  /// Abandona el cambio y cierra la sesión temporal que abrió el enlace.
  Future<void> cancelar() => _repository.cancelarRecuperacion();

  void usarOtroCorreo() {
    _timer?.cancel();
    segundosParaReenviar = 0;
    correoEnviado = null;
    errorMessage = '';
    notifyListeners();
  }

  Future<bool> _ejecutar(Future<void> Function() accion) async {
    if (isLoading) return false;
    isLoading = true;
    errorMessage = '';
    notifyListeners();
    try {
      await accion();
      return true;
    } on AuthFailure catch (e) {
      errorMessage = e.message;
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _iniciarEspera() {
    segundosParaReenviar = esperaReenvio;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (--segundosParaReenviar <= 0) timer.cancel();
      notifyListeners();
    });
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
