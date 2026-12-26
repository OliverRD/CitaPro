import 'package:flutter_application_1/domain/usecases/calendario_entity.dart';

class CalendarioModel extends CalendarioCitaEntity {
  const CalendarioModel({
    required super.idCita,
    required super.nombreCliente,
    super.fotoCliente,
    required super.servicioPrincipal,
    required super.hora,
    required super.horaFin,
    required super.estado,
    required super.inicioMinutos,
    required super.finMinutos,
  });

  factory CalendarioModel.fromJson(Map<String, dynamic> json) {
    final cliente = json['usuarios'] as Map<String, dynamic>? ?? {};
    final detalles = json['detalle_cita'] as List? ?? [];
    final servicios = <String>[];
    var duracion = 0;
    for (final d in detalles) {
      final servicio = d['servicios'] as Map<String, dynamic>? ?? {};
      if (servicio['nombre'] case final String nombre) servicios.add(nombre);
      duracion += (servicio['duracion'] as num?)?.toInt() ?? 30;
    }
    if (detalles.isEmpty) duracion = 30;

    final hora = (json['hora'] as String).substring(0, 5);
    final partes = hora.split(':');
    final inicio = int.parse(partes[0]) * 60 + int.parse(partes[1]);
    final fin = inicio + duracion;
    final horaFin =
        '${(fin ~/ 60 % 24).toString().padLeft(2, '0')}:'
        '${(fin % 60).toString().padLeft(2, '0')}';

    return CalendarioModel(
      idCita: json['id_cita'] as int,
      nombreCliente: cliente['nombreUser'] ?? 'Cliente',
      fotoCliente: cliente['foto'],
      servicioPrincipal: servicios.isEmpty ? 'Servicio' : servicios.join(', '),
      hora: hora,
      horaFin: horaFin,
      estado: json['estado'] as String,
      inicioMinutos: inicio,
      finMinutos: fin,
    );
  }
}
