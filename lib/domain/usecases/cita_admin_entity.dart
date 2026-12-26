class CitaAdminEntity {
  final int idCita;
  final String nombreCliente;
  final String? fotoCliente;
  final String telefonoCliente;
  final String nombreProfesional;
  final String servicioPrincipal;
  final List<String> servicios;
  final int duracionMinutos;
  final DateTime fechaCita;
  final String hora;
  final String estado;
  final double total;
  final String? motivo;
  final String? horaInicioReal;
  final String? horaFinReal;

  const CitaAdminEntity({
    required this.idCita,
    required this.nombreCliente,
    this.fotoCliente,
    required this.telefonoCliente,
    required this.nombreProfesional,
    required this.servicioPrincipal,
    required this.servicios,
    required this.duracionMinutos,
    required this.fechaCita,
    required this.hora,
    required this.estado,
    required this.total,
    this.motivo,
    this.horaInicioReal,
    this.horaFinReal,
  });

  /// Cuánto antes de su hora puede empezar una cita, aunque sea la víspera.
  static const _adelantoMaximo = Duration(hours: 2);

  /// Desde cuánto antes de su hora una cita confirmada pide que la inicies.
  static const _avisoInicio = Duration(minutes: 15);

  DateTime get inicioProgramado => _enFecha(hora) ?? fechaCita;

  DateTime get finProgramado =>
      inicioProgramado.add(Duration(minutes: duracionMinutos));

  /// La base de datos solo guarda la hora de inicio real, sin fecha. Se deduce
  /// a partir de [fechaCita]: una cita de las 23:30 iniciada a las 00:10 empezó
  /// al día siguiente, y una de las 00:10 iniciada a las 23:55, la víspera.
  DateTime? get inicioReal {
    final real = horaInicioReal;
    if (real == null) return null;
    final mismoDia = _enFecha(real);
    if (mismoDia == null) return null;

    final vispera = _enFecha(real, dias: -1)!;
    if (!vispera.isBefore(inicioProgramado.subtract(_adelantoMaximo))) {
      return vispera;
    }
    if (inicioProgramado.difference(mismoDia) > const Duration(hours: 12)) {
      return _enFecha(real, dias: 1);
    }
    return mismoDia;
  }

  /// Fin previsto de una cita en curso, contado desde su inicio real.
  DateTime? get finEsperado =>
      inicioReal?.add(Duration(minutes: duracionMinutos));

  bool get debeFinalizarAutomaticamente => debeFinalizarEn(DateTime.now());

  bool debeFinalizarEn(DateTime ahora) {
    final fin = finEsperado;
    return estado == 'en_curso' && fin != null && ahora.isAfter(fin);
  }

  /// Una cita se puede iniciar desde el mismo día (o hasta dos horas antes, si
  /// es de madrugada). Las de fechas pasadas también, para poder cerrarlas.
  bool puedeIniciarseEn(DateTime ahora) {
    if (estado != 'confirmada') return false;
    final vispera = inicioProgramado.subtract(_adelantoMaximo);
    final desde = vispera.isBefore(fechaCita) ? vispera : fechaCita;
    return !ahora.isBefore(desde);
  }

  bool esDelDia(DateTime dia) =>
      fechaCita.year == dia.year &&
      fechaCita.month == dia.month &&
      fechaCita.day == dia.day;

  /// Citas en curso, solicitudes de hoy sin responder y confirmadas de hoy cuya
  /// hora está a punto de llegar o ya pasó.
  bool requiereAccionEn(DateTime ahora) => switch (estado) {
    'en_curso' => true,
    'pendiente' => esDelDia(ahora),
    'confirmada' =>
      esDelDia(ahora) &&
          !ahora.isBefore(inicioProgramado.subtract(_avisoInicio)),
    _ => false,
  };

  DateTime? _enFecha(String horaTexto, {int dias = 0}) {
    final partes = horaTexto.split(':');
    if (partes.length < 2) return null;
    final h = int.tryParse(partes[0]);
    final m = int.tryParse(partes[1]);
    if (h == null || m == null) return null;
    return DateTime(
      fechaCita.year,
      fechaCita.month,
      fechaCita.day + dias,
      h,
      m,
    );
  }
}
