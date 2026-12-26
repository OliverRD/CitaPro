/// Fallo de autenticación con un mensaje listo para mostrar al usuario.
class AuthFailure implements Exception {
  final String message;

  const AuthFailure(this.message);

  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Devuelve el perfil o lanza [AuthFailure].
  Future<Map<String, dynamic>> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  /// Lanza [AuthFailure] si la cuenta no se puede crear.
  Future<void> signUp({
    required String name,
    required String cedula,
    required String email,
    required String password,
    required String cellphone,
  });

  /// Devuelve el perfil, `null` si el usuario cancela, o lanza [AuthFailure].
  Future<Map<String, dynamic>?> signInWithGoogle();

  /// Envía el enlace para crear otra contraseña. No indica si la cuenta existe.
  Future<void> enviarEnlaceRecuperacion(String email);

  /// Guarda la contraseña tras abrir el enlace y cierra todas las sesiones.
  Future<void> restablecerContrasena(String nueva);

  /// Cierra la sesión temporal que abre el enlace.
  Future<void> cancelarRecuperacion();
}
