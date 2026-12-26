import 'dart:typed_data';

import 'package:flutter_application_1/presentation/viewmodels/profile_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reconoce el tipo real de la imagen', () {
    Uint8List b(List<int> x) => Uint8List.fromList(x);
    expect(tipoDeImagen(b([0xFF, 0xD8, 0xFF, 0xE0])), 'image/jpeg');
    expect(tipoDeImagen(b([0x89, 0x50, 0x4E, 0x47, 0])), 'image/png');
    expect(tipoDeImagen(b('RIFF1234WEBP'.codeUnits)), 'image/webp');
    expect(tipoDeImagen(b('RIFF1234WAVE'.codeUnits)), isNull);
    expect(tipoDeImagen(b('GIF89a'.codeUnits)), isNull);
    expect(tipoDeImagen(b([])), isNull);
  });

  test('valida nombre y teléfono', () {
    expect(validarNombre('  '), isNotNull);
    expect(validarNombre('Ana'), isNull);
    expect(validarTelefono(''), isNull);
    expect(validarTelefono('(809) 555-1234'), isNull);
    expect(validarTelefono('+18095551234'), isNull);
    expect(validarTelefono('12345'), isNotNull);
    expect(validarTelefono('809555abcd'), isNotNull);
    expect(limpiarTelefono('(809) 555-1234'), '8095551234');
  });

  test('valida la contraseña nueva', () {
    expect(validarNuevaContrasena('12345', actual: 'x'), isNotNull);
    expect(validarNuevaContrasena('secreta', actual: 'secreta'), isNotNull);
    expect(validarNuevaContrasena('secreta', actual: 'otra'), isNull);
    expect(validarConfirmacion('a', nueva: 'b'), isNotNull);
    expect(validarConfirmacion('a', nueva: 'a'), isNull);
  });
}
