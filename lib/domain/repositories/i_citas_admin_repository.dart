import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';

/// Los cambios de estado solo se aplican si la cita sigue en el estado previo
/// esperado. Devuelven la cita actualizada, o null si no se cambió ninguna fila.
abstract class ICitasAdminRepository {
  Future<List<CitaAdminEntity>> getCitas(int idNegocio, {String? filtroEstado});
  Future<CitaAdminEntity> getDetalleCita(int idCita);

  /// pendiente → confirmada
  Future<CitaAdminEntity?> confirmarCita(int idCita);

  /// pendiente → rechazada
  Future<CitaAdminEntity?> rechazarCita(int idCita, String motivo);

  /// confirmada → en_curso
  Future<CitaAdminEntity?> iniciarCita(int idCita);

  /// en_curso → completada. [fin] es la hora de cierre; por defecto, ahora.
  Future<CitaAdminEntity?> finalizarCita(int idCita, {DateTime? fin});
}
