class CalendarioCitaEntity {
  final int idCita;
  final String nombreCliente;
  final String? fotoCliente;
  final String servicioPrincipal;
  final String hora;
  final String horaFin;
  final String estado;

  /// Minutos desde las 00:00 del día. [finMinutos] supera 1440 si la cita
  /// termina después de medianoche.
  final int inicioMinutos;
  final int finMinutos;

  const CalendarioCitaEntity({
    required this.idCita,
    required this.nombreCliente,
    this.fotoCliente,
    required this.servicioPrincipal,
    required this.hora,
    required this.horaFin,
    required this.estado,
    required this.inicioMinutos,
    required this.finMinutos,
  });
}
