import '../../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required String email,
    required String password,
  }) async {
    final correo = email.trim();
    if (!correo.contains('@')) {
      throw const AuthFailure('Escribe un correo electrónico válido.');
    }
    if (password.isEmpty) {
      throw const AuthFailure('Escribe tu contraseña.');
    }
    return repository.signInWithEmailAndPassword(
      email: correo,
      password: password,
    );
  }
}
