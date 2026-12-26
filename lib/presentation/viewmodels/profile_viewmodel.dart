import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Datos de la cuenta con sesión iniciada. Las acciones devuelven null si
/// salieron bien, o el mensaje de error para mostrar.
class ProfileViewModel extends ChangeNotifier {
  static const _maxBytesFoto = 5 * 1024 * 1024;
  static const _errorConexion =
      'No pudimos guardar los cambios. Revisa tu conexión e inténtalo de nuevo.';

  final SupabaseClient _supabaseClient = Supabase.instance.client;
  StreamSubscription<AuthState>? _authSubscription;

  /// Cuenta a la que pertenecen los datos de este objeto.
  String? _authId;
  int _carga = 0;
  bool _disposed = false;

  bool _isLoading = false;
  bool _tieneDatos = false;
  bool _isSubiendoFoto = false;
  bool _isGuardando = false;
  String _userName = '';
  String _userEmail = '';
  String _userPhone = '';
  String? _userPhotoUrl;
  String _errorMessage = '';

  // Getters públicos
  bool get isLoading => _isLoading;
  bool get tieneDatos => _tieneDatos;
  bool get isSubiendoFoto => _isSubiendoFoto;
  bool get isGuardando => _isGuardando;
  String get userName => _userName;
  String get userEmail => _userEmail;
  String get userPhone => _userPhone;
  String? get userPhotoUrl => _userPhotoUrl;
  String get errorMessage => _errorMessage;

  /// Falso para quien solo entra con Google: no tiene contraseña en CitaPro.
  bool get tieneContrasena {
    final proveedores =
        _supabaseClient.auth.currentUser?.appMetadata['providers'];
    return proveedores is! List ||
        proveedores.isEmpty ||
        proveedores.contains('email');
  }

  ProfileViewModel() {
    _authSubscription = _supabaseClient.auth.onAuthStateChange.listen(
      (_) => _sincronizarSesion(),
      onError: (Object e) => debugPrint('Error de sesión: $e'),
    );
    _sincronizarSesion();
  }

  // Supabase repite los eventos antiguos a cada oyente nuevo, así que manda la
  // sesión actual y no el tipo de evento.
  void _sincronizarSesion() {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      if (_authId != null) _limpiar();
    } else if (user.id != _authId ||
        (_errorMessage.isNotEmpty && !_isLoading)) {
      loadUserData();
    } else if (_tieneDatos && _userEmail != (user.email ?? '')) {
      _userEmail = user.email ?? '';
      _notificar();
    }
  }

  Future<void> loadUserData() async {
    final user = _supabaseClient.auth.currentUser;
    if (user == null) {
      _limpiar();
      return;
    }
    if (user.id != _authId) {
      _vaciarDatos();
      _authId = user.id;
    }

    final carga = ++_carga;
    _isLoading = true;
    _errorMessage = '';
    _notificar();

    try {
      final data = await _supabaseClient
          .from('usuarios')
          .select('*')
          .eq('auth_id', user.id)
          .maybeSingle();
      if (carga != _carga) return;

      // Sin fila en 'usuarios' (primer acceso con Google) valen los metadatos.
      final meta = user.userMetadata ?? const {};
      _userEmail = user.email ?? '';
      _userName =
          _texto(data?['nombreUser']) ?? _texto(meta['full_name']) ?? '';
      _userPhone = _texto(data?['telefonoUser']) ?? '';
      _userPhotoUrl =
          _url(data?['foto']) ??
          _url(meta['avatar_url']) ??
          _url(meta['picture']);
      _tieneDatos = true;
    } catch (e) {
      debugPrint('Error cargando el perfil: $e');
      if (carga != _carga) return;
      _errorMessage = 'No pudimos cargar tu perfil';
    }
    _isLoading = false;
    _notificar();
  }

  Future<String?> actualizarDatos({
    required String nombre,
    required String telefono,
  }) => _guardar((userId) async {
    final cambios = {
      'nombreUser': nombre.trim(),
      'telefonoUser': limpiarTelefono(telefono),
    };
    await _actualizarUsuario(userId, cambios);
    if (_authId != userId) return null;
    _descartarCarga();
    _userName = cambios['nombreUser']!;
    _userPhone = cambios['telefonoUser']!;
    return null;
  });

  /// Comprueba la contraseña actual antes de cambiarla.
  Future<String?> cambiarContrasena({
    required String actual,
    required String nueva,
  }) => _guardar((userId) async {
    final auth = _supabaseClient.auth;
    final correo = auth.currentUser?.email;
    if (correo == null || !tieneContrasena) {
      return 'Tu cuenta no usa contraseña en CitaPro.';
    }
    try {
      await auth.signInWithPassword(email: correo, password: actual);
    } on AuthException catch (e) {
      if (e.code == 'invalid_credentials') {
        return 'La contraseña actual no es correcta.';
      }
      rethrow;
    }
    await auth.updateUser(
      UserAttributes(password: nueva, currentPassword: actual),
    );
    return null;
  });

  Future<String?> _guardar(
    Future<String?> Function(String userId) accion,
  ) async {
    if (_isGuardando) return 'Ya se están guardando los cambios.';
    final userId = _supabaseClient.auth.currentUser?.id;
    if (userId == null) return 'Tu sesión terminó. Vuelve a entrar.';

    _isGuardando = true;
    _notificar();
    try {
      return await accion(userId);
    } on AuthException catch (e) {
      debugPrint('Error de autenticación: ${e.code}');
      return mensajeDeAuth(e.code) ?? _errorConexion;
    } catch (e) {
      debugPrint('Error guardando el perfil: $e');
      return _errorConexion;
    } finally {
      _isGuardando = false;
      _notificar();
    }
  }

  Future<String?> subirFotoUsuario(Uint8List bytes) async {
    if (_isSubiendoFoto) return 'Ya se está subiendo una foto.';
    final tipo = tipoDeImagen(bytes);
    if (tipo == null) return 'Elige una imagen JPG, PNG o WebP.';
    if (bytes.length > _maxBytesFoto) {
      return 'La foto pesa más de 5 MB. Elige una más pequeña.';
    }
    final userId = _supabaseClient.auth.currentUser?.id;
    if (userId == null) return 'Tu sesión terminó. Vuelve a entrar.';

    _isSubiendoFoto = true;
    _notificar();
    try {
      // El nombre no cambia aunque la imagen sea JPG, para reemplazar la
      // anterior; el formato real va en contentType.
      final archivo = 'avatar_$userId.png';
      final bucket = _supabaseClient.storage.from('usuarios');
      await bucket.uploadBinary(
        archivo,
        bytes,
        fileOptions: FileOptions(
          cacheControl: '0',
          upsert: true,
          contentType: tipo,
        ),
      );
      final url =
          '${bucket.getPublicUrl(archivo)}'
          '?v=${DateTime.now().millisecondsSinceEpoch}';
      await _actualizarUsuario(userId, {'foto': url});
      if (_authId == userId) {
        _descartarCarga();
        _userPhotoUrl = url;
      }
      return null;
    } catch (e) {
      debugPrint('Error subiendo la foto: $e');
      return 'No pudimos cambiar la foto. Revisa tu conexión e inténtalo de nuevo.';
    } finally {
      _isSubiendoFoto = false;
      _notificar();
    }
  }

  // Un update que no toca ninguna fila no da error en Supabase.
  Future<void> _actualizarUsuario(
    String userId,
    Map<String, dynamic> cambios,
  ) async {
    final filas = await _supabaseClient
        .from('usuarios')
        .update(cambios)
        .eq('auth_id', userId)
        .select('id_usuario');
    if (filas.isEmpty) throw StateError('No se actualizó ningún usuario');
  }

  /// Devuelve true si la sesión quedó cerrada en este dispositivo.
  Future<bool> signOut() async {
    try {
      await _supabaseClient.auth.signOut();
    } catch (e) {
      // Sin conexión, Supabase borra la sesión local y después lanza el error.
      debugPrint('Error cerrando sesión en el servidor: $e');
    }
    return _supabaseClient.auth.currentSession == null;
  }

  /// Una carga pedida antes de guardar traería los datos viejos.
  void _descartarCarga() {
    _carga++;
    _isLoading = false;
  }

  void _vaciarDatos() {
    _authId = null;
    _tieneDatos = false;
    _userName = '';
    _userEmail = '';
    _userPhone = '';
    _userPhotoUrl = null;
    _errorMessage = '';
  }

  void _limpiar() {
    _descartarCarga();
    _vaciarDatos();
    _notificar();
  }

  static String? _texto(dynamic valor) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  static String? _url(dynamic valor) {
    final url = _texto(valor);
    return url != null && url.startsWith('http') ? url : null;
  }

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}

/// Tipo MIME según los primeros bytes, o null si no es JPG, PNG ni WebP.
String? tipoDeImagen(Uint8List b) {
  bool empieza(List<int> firma, [int desde = 0]) =>
      b.length >= desde + firma.length &&
      listEquals(b.sublist(desde, desde + firma.length), firma);

  if (empieza([0xFF, 0xD8, 0xFF])) return 'image/jpeg';
  if (empieza([0x89, 0x50, 0x4E, 0x47])) return 'image/png';
  if (empieza('RIFF'.codeUnits) && empieza('WEBP'.codeUnits, 8)) {
    return 'image/webp';
  }
  return null;
}

/// Mensaje para los errores de Supabase Auth que la persona puede resolver.
String? mensajeDeAuth(String? codigo) => switch (codigo) {
  'same_password' => 'La contraseña nueva debe ser distinta de la actual.',
  'weak_password' =>
    'Esa contraseña es muy débil. Usa una más larga y variada.',
  'over_request_rate_limit' =>
    'Demasiados intentos. Espera unos minutos y vuelve a probar.',
  _ => null,
};

String? validarNombre(String? valor) =>
    (valor ?? '').trim().isEmpty ? 'Escribe tu nombre' : null;

/// Quita espacios, guiones y paréntesis.
String limpiarTelefono(String valor) =>
    valor.replaceAll(RegExp(r'[\s()-]'), '');

/// Opcional. Misma regla que el registro: de 7 a 15 dígitos, con + opcional.
String? validarTelefono(String? valor) {
  final telefono = limpiarTelefono(valor ?? '');
  return telefono.isEmpty || RegExp(r'^\+?\d{7,15}$').hasMatch(telefono)
      ? null
      : 'Escribe entre 7 y 15 números';
}

String? validarNuevaContrasena(String? nueva, {required String actual}) {
  if ((nueva ?? '').length < 6) return 'Usa al menos 6 caracteres';
  if (nueva == actual) return 'Debe ser distinta de la actual';
  return null;
}

String? validarConfirmacion(String? valor, {required String nueva}) =>
    valor == nueva ? null : 'Las contraseñas no coinciden';
