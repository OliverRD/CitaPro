import 'package:flutter/material.dart';
import 'package:flutter_application_1/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/domain/usecases/auth/login_with_google_usecase.dart';
import '../../domain/usecases/auth/login_usecase.dart';

class LoginViewModel extends ChangeNotifier {
  final LoginUseCase _loginUseCase;
  final LoginWithGoogleUseCase _loginWithGoogleUseCase;

  LoginViewModel(this._loginUseCase, this._loginWithGoogleUseCase);

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  String _errorMessage = '';
  Map<String, dynamic>? _currentUser;

  /// Hay un acceso en curso, con correo o con Google.
  bool get isLoading => _isLoading;
  bool get isGoogleLoading => _isGoogleLoading;
  String get errorMessage => _errorMessage;
  Map<String, dynamic>? get currentUser => _currentUser;

  /// Rol del usuario actual; sin rol asignado se trata como cliente.
  int get idRol => (_currentUser?['id_rol'] as int?) ?? 1;

  void setCurrentUser(Map<String, dynamic> user) {
    _currentUser = user;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage.isEmpty) return;
    _errorMessage = '';
    notifyListeners();
  }

  Future<bool> login(String email, String password) =>
      _entrar(() => _loginUseCase(email: email, password: password));

  Future<bool> loginWithGoogle() =>
      _entrar(_loginWithGoogleUseCase.call, google: true);

  /// Devuelve true solo si hay un usuario con perfil. Ignora los toques
  /// repetidos mientras haya un acceso en curso.
  Future<bool> _entrar(
    Future<Map<String, dynamic>?> Function() acceso, {
    bool google = false,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _isGoogleLoading = google;
    _errorMessage = '';
    _currentUser = null;
    notifyListeners();

    try {
      _currentUser = await acceso();
      if (_currentUser == null) {
        _errorMessage =
            'No se completó el acceso con Google. Inténtalo de nuevo.';
      }
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Error inesperado al iniciar sesión: ${e.runtimeType}');
      _errorMessage = 'No pudimos iniciar sesión. Inténtalo de nuevo.';
    } finally {
      _isLoading = false;
      _isGoogleLoading = false;
      notifyListeners();
    }
    return _currentUser != null;
  }
}
