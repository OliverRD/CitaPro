import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_application_1/domain/repositories/i_citas_admin_repository.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/data/models/cita_admin_model.dart';

class CitasAdminRepository implements ICitasAdminRepository {
  final _supabase = Supabase.instance.client;

  static const _select = '''
    id_cita, fecha_cita, hora, estado, total,
    motivo_cancelacion, hora_inicio_real, hora_fin_real,
    usuarios!citas_id_cliente_fkey(
      nombreUser, foto, telefonoUser
    ),
    profesionales(
      usuarios(nombreUser)
    ),
    detalle_cita(
      servicios(nombre, duracion)
    )
  ''';

  @override
  Future<List<CitaAdminEntity>> getCitas(
    int idNegocio, {
    String? filtroEstado,
  }) async {
    var query = _supabase
        .from('citas')
        .select(_select)
        .eq('id_negocio', idNegocio);

    if (filtroEstado != null && filtroEstado != 'todas') {
      query = query.eq('estado', filtroEstado);
    }

    // Descendente: si el servidor limita las filas, se pierden las más antiguas
    // y no las próximas.
    final res = await query
        .order('fecha_cita', ascending: false)
        .order('hora', ascending: false);

    return (res as List).map((json) => CitaAdminModel.fromJson(json)).toList();
  }

  @override
  Future<CitaAdminEntity> getDetalleCita(int idCita) async {
    final res = await _supabase
        .from('citas')
        .select(_select)
        .eq('id_cita', idCita)
        .single();
    return CitaAdminModel.fromJson(res);
  }

  @override
  Future<CitaAdminEntity?> confirmarCita(int idCita) =>
      _cambiarEstado(idCita, desde: 'pendiente', a: 'confirmada');

  @override
  Future<CitaAdminEntity?> rechazarCita(int idCita, String motivo) =>
      _cambiarEstado(
        idCita,
        desde: 'pendiente',
        a: 'rechazada',
        extra: {'motivo_cancelacion': motivo},
      );

  @override
  Future<CitaAdminEntity?> iniciarCita(int idCita) => _cambiarEstado(
    idCita,
    desde: 'confirmada',
    a: 'en_curso',
    extra: {'hora_inicio_real': _horaTexto(DateTime.now())},
  );

  @override
  Future<CitaAdminEntity?> finalizarCita(int idCita, {DateTime? fin}) =>
      _cambiarEstado(
        idCita,
        desde: 'en_curso',
        a: 'completada',
        extra: {'hora_fin_real': _horaTexto(fin ?? DateTime.now())},
      );

  /// El filtro por estado previo va en el propio update: si otra persona cambió
  /// la cita antes, no se actualiza ninguna fila y se devuelve null.
  Future<CitaAdminEntity?> _cambiarEstado(
    int idCita, {
    required String desde,
    required String a,
    Map<String, dynamic> extra = const {},
  }) async {
    final filas = await _supabase
        .from('citas')
        .update({'estado': a, ...extra})
        .eq('id_cita', idCita)
        .eq('estado', desde)
        .select(_select);
    return filas.isEmpty ? null : CitaAdminModel.fromJson(filas.first);
  }

  String _horaTexto(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:00';
}
