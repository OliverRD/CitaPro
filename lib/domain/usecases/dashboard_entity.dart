class ResumenDiaEntity {
  final int totalCitas;
  final int confirmadas;
  final int pendientes;
  final int completadas;

  /// Canceladas por el cliente y rechazadas por el negocio.
  final int canceladas;
  final double ingresosHoy;

  const ResumenDiaEntity({
    required this.totalCitas,
    required this.confirmadas,
    required this.pendientes,
    required this.completadas,
    required this.canceladas,
    required this.ingresosHoy,
  });
}

class ProximaCitaEntity {
  final int idCita;
  final String hora;
  final String servicio;
  final String cliente;
  final String estado;

  const ProximaCitaEntity({
    required this.idCita,
    required this.hora,
    required this.servicio,
    required this.cliente,
    required this.estado,
  });
}

class ServicioPopularEntity {
  final String nombre;
  final int totalCitas;

  const ServicioPopularEntity({required this.nombre, required this.totalCitas});
}

class AdminInfoEntity {
  final String nombre;
  final String? foto;

  const AdminInfoEntity({required this.nombre, this.foto});
}

/// La cuenta no tiene ningún negocio asociado.
class SinNegocioException implements Exception {
  const SinNegocioException();
}
