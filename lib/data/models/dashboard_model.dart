import 'package:flutter_application_1/domain/usecases/dashboard_entity.dart';

class AdminInfoModel extends AdminInfoEntity {
  const AdminInfoModel({required super.nombre, super.foto});

  factory AdminInfoModel.fromJson(Map<String, dynamic> json) {
    return AdminInfoModel(
      nombre: json['nombreUser'] ?? 'Administrador',
      foto: json['foto'],
    );
  }
}

class ProximaCitaModel extends ProximaCitaEntity {
  const ProximaCitaModel({
    required super.idCita,
    required super.hora,
    required super.servicio,
    required super.cliente,
    required super.estado,
  });

  factory ProximaCitaModel.fromJson(Map<String, dynamic> json) {
    final hora = json['hora'].toString().substring(0, 5);
    final servicios = [
      for (final d in json['detalle_cita'] as List? ?? [])
        if (d['servicios']?['nombre'] case final String nombre) nombre,
    ];
    final servicio = servicios.isEmpty ? 'Servicio' : servicios.join(', ');
    final cliente = json['usuarios']?['nombreUser'] ?? 'Cliente';
    final estado = json['estado'] ?? 'pendiente';

    return ProximaCitaModel(
      idCita: json['id_cita'] as int,
      hora: hora,
      servicio: servicio,
      cliente: cliente,
      estado: estado,
    );
  }
}

class ServicioPopularModel extends ServicioPopularEntity {
  const ServicioPopularModel({
    required super.nombre,
    required super.totalCitas,
  });

  factory ServicioPopularModel.fromJson(Map<String, dynamic> json) {
    return ServicioPopularModel(
      nombre: json['servicios']['nombre'],
      totalCitas: json['count'],
    );
  }
}
