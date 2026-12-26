class Booking {
  static const estadosFinales = {'completada', 'cancelada', 'rechazada'};
  static const estadosCancelables = {'pendiente', 'confirmada'};

  final int idCita;
  final int idNegocio;
  final String businessName;

  /// Nombres de todos los servicios de la cita, separados por comas.
  final String serviceName;
  final int idServicio;
  final int idProfesional;
  final String nombreProfesional;

  /// Fecha en formato AAAA-MM-DD.
  final String date;

  /// Hora en formato HH:MM.
  final String time;
  final String status;
  final double total;

  /// Motivo de la cancelación o del rechazo, si lo hay.
  final String? motivo;

  /// El cliente la quitó de su historial.
  final bool ocultaCliente;

  const Booking({
    required this.idCita,
    required this.idNegocio,
    required this.businessName,
    required this.serviceName,
    required this.idServicio,
    required this.idProfesional,
    required this.nombreProfesional,
    required this.date,
    required this.time,
    required this.status,
    required this.total,
    this.motivo,
    this.ocultaCliente = false,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    final servicios = [
      for (final d in json['detalle_cita'] as List? ?? const [])
        if (d['servicios'] case final Map<String, dynamic> s) s,
    ];
    final nombres = [for (final s in servicios) ?s['nombre'] as String?];
    final profesional = json['profesionales'] as Map<String, dynamic>? ?? {};
    final usuarioProfesional =
        profesional['usuarios'] as Map<String, dynamic>? ?? {};
    final negocio = json['negocio'] as Map<String, dynamic>? ?? {};
    final hora = json['hora'] as String? ?? '';
    final motivo = (json['motivo_cancelacion'] as String?)?.trim() ?? '';

    return Booking(
      idCita: json['id_cita'] as int,
      idNegocio: json['id_negocio'] as int? ?? 0,
      businessName: negocio['nombre'] as String? ?? 'Negocio',
      serviceName: nombres.isEmpty ? 'Servicio' : nombres.join(', '),
      idServicio: servicios.isEmpty
          ? 0
          : servicios.first['id_servicio'] as int? ?? 0,
      idProfesional: json['id_profesional'] as int? ?? 0,
      nombreProfesional:
          usuarioProfesional['nombreUser'] as String? ?? 'Profesional',
      date: json['fecha_cita'] as String,
      time: hora.length >= 5 ? hora.substring(0, 5) : hora,
      status: json['estado'] as String,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      motivo: motivo.isEmpty ? null : motivo,
      ocultaCliente: json['oculta_cliente'] as bool? ?? false,
    );
  }

  /// Va al historial si ya pasó su día ([hoy] en AAAA-MM-DD) o está cerrada.
  bool enHistorial(String hoy) =>
      date.compareTo(hoy) < 0 || estadosFinales.contains(status);

  bool get cancelable => estadosCancelables.contains(status);
}
