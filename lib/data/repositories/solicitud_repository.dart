import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_application_1/domain/repositories/i_solicitud_repository.dart';
import 'package:flutter_application_1/domain/usecases/solicitud_entity.dart';
import 'package:flutter_application_1/data/models/solicitud_model.dart';

class SolicitudRepository implements ISolicitudRepository {
  final _supabase = Supabase.instance.client;

  /// Id en `usuarios` de la sesión actual, o `null` si no hay sesión o perfil.
  Future<int?> obtenerIdUsuario() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final fila = await _supabase
        .from('usuarios')
        .select('id_usuario')
        .eq('auth_id', user.id)
        .maybeSingle();
    return fila?['id_usuario'] as int?;
  }

  @override
  Future<void> crearSolicitud(SolicitudEntity solicitud) async {
    final model = SolicitudModel(
      idUsuario: solicitud.idUsuario,
      idCategoria: solicitud.idCategoria,
      nombreNegocio: solicitud.nombreNegocio,
      descripcion: solicitud.descripcion,
      telefono: solicitud.telefono,
      imagen: solicitud.imagen,
      direccion: solicitud.direccion,
      ciudad: solicitud.ciudad,
      provincia: solicitud.provincia,
      referencia: solicitud.referencia,
    );

    await _supabase.from('solicitudes_negocio').insert({
      ...model.toJson(),
      // El constructor de SolicitudModel no admite las redes sociales, así que
      // toJson() las deja siempre en null.
      'instagram': solicitud.instagram,
      'facebook': solicitud.facebook,
      'whatsapp': solicitud.whatsapp,
      'tiktok': solicitud.tiktok,
    });
  }
}
