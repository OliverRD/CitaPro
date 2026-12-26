/// Validaciones compartidas por el acceso, el registro y el alta de negocios.
abstract final class FormValidators {
  static final _correo = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');
  static final _telefono = RegExp(r'^\+?\d{10,15}$');

  static String? Function(String?) requerido(String mensaje) =>
      (valor) => (valor ?? '').trim().isEmpty ? mensaje : null;

  static String? correo(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu correo.';
    return _correo.hasMatch(texto)
        ? null
        : 'Revisa el correo. Ejemplo: nombre@correo.com';
  }

  /// Cédula dominicana: 11 dígitos, con o sin guiones.
  static String? cedula(String? valor) {
    final texto = (valor ?? '').trim();
    if (texto.isEmpty) return 'Escribe tu cédula.';
    return RegExp(r'^\d{11}$').hasMatch(texto.replaceAll(RegExp(r'[\s-]'), ''))
        ? null
        : 'La cédula tiene 11 dígitos. Ejemplo: 001-1234567-8';
  }

  /// Quita espacios, guiones, puntos y paréntesis.
  static String limpiarTelefono(String valor) =>
      valor.replaceAll(RegExp(r'[\s().-]'), '');

  static String? telefono(String? valor) {
    final texto = limpiarTelefono(valor ?? '');
    if (texto.isEmpty) return 'Escribe tu número de celular.';
    return telefonoOpcional(texto);
  }

  static String? telefonoOpcional(String? valor) {
    final texto = limpiarTelefono(valor ?? '');
    return texto.isEmpty || _telefono.hasMatch(texto)
        ? null
        : 'Revisa el número. Ejemplo: 829 123 4567';
  }
}
