import 'package:flutter/material.dart';
import 'package:flutter_application_1/domain/usecases/solicitud_entity.dart';
import 'package:flutter_application_1/data/repositories/solicitud_repository.dart';

class SolicitudViewModel extends ChangeNotifier {
  final SolicitudRepository _repository = SolicitudRepository();

  final nombreController = TextEditingController();
  final telefonoController = TextEditingController();
  final descripcionController = TextEditingController();
  final instagramController = TextEditingController();
  final facebookController = TextEditingController();
  final whatsappController = TextEditingController();
  final tiktokController = TextEditingController();

  final direccionController = TextEditingController();
  final ciudadController = TextEditingController();
  final provinciaController = TextEditingController();
  final referenciaController = TextEditingController();

  bool isLoading = false;
  String? error;
  bool enviado = false;
  bool _disposed = false;

  List<TextEditingController> get _controllers => [
    nombreController,
    telefonoController,
    descripcionController,
    instagramController,
    facebookController,
    whatsappController,
    tiktokController,
    direccionController,
    ciudadController,
    provinciaController,
    referenciaController,
  ];

  /// Hay datos escritos que se perderían al salir.
  bool get tieneDatos => _controllers.any((c) => c.text.trim().isNotEmpty);

  static String? _opcional(TextEditingController controller) {
    final texto = controller.text.trim();
    return texto.isEmpty ? null : texto;
  }

  /// Envía la solicitud del usuario con sesión iniciada. El resultado queda en
  /// [enviado] o en [error].
  Future<void> enviarSolicitud({required int idCategoria}) async {
    if (isLoading || enviado) return;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final idUsuario = await _repository.obtenerIdUsuario();
      if (idUsuario == null) {
        error = 'No encontramos tu sesión. Cierra sesión y vuelve a entrar.';
        return;
      }

      await _repository.crearSolicitud(
        SolicitudEntity(
          idUsuario: idUsuario,
          idCategoria: idCategoria,
          nombreNegocio: nombreController.text.trim(),
          descripcion: descripcionController.text.trim(),
          instagram: _opcional(instagramController),
          facebook: _opcional(facebookController),
          whatsapp: _opcional(whatsappController),
          tiktok: _opcional(tiktokController),
          telefono: _opcional(telefonoController),
          direccion: direccionController.text.trim(),
          ciudad: ciudadController.text.trim(),
          provincia: provinciaController.text.trim(),
          referencia: _opcional(referenciaController),
        ),
      );
      enviado = true;
    } catch (e) {
      debugPrint('Error al enviar la solicitud: ${e.runtimeType}');
      error =
          'No pudimos enviar tu solicitud. Revisa tu conexión e inténtalo de nuevo.';
    } finally {
      isLoading = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }
}
