import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';

class ClienteModel extends ClienteEntity {
  const ClienteModel({
    required super.idUsuario,
    required super.nombre,
    required super.telefono,
    required super.correo,
    super.foto,
    required super.totalCitas,
    super.totalVisitas,
    super.ultimaVisita,
    super.primeraVisita,
    required super.totalInvertido,
    required super.serviciosRecibidos,
    super.alergias,
    super.preferencias,
    super.observaciones,
  });

  factory ClienteModel.fromJson(Map<String, dynamic> json) {
    final citas = json['citas'] as List? ?? [];

    DateTime? ultimaVisita;
    DateTime? primeraVisita;
    var totalVisitas = 0;
    var totalInvertido = 0.0;
    final servicios = <String>{};

    // Visitas, dinero y servicios: solo citas que sí se realizaron.
    for (final cita in citas) {
      if (!const ['completada', 'en_curso'].contains(cita['estado'])) continue;

      totalVisitas++;
      totalInvertido += (cita['total'] as num?)?.toDouble() ?? 0;

      final fecha = DateTime.tryParse(cita['fecha_cita']?.toString() ?? '');
      if (fecha != null) {
        if (ultimaVisita == null || fecha.isAfter(ultimaVisita)) {
          ultimaVisita = fecha;
        }
        if (primeraVisita == null || fecha.isBefore(primeraVisita)) {
          primeraVisita = fecha;
        }
      }

      for (final detalle in cita['detalle_cita'] as List? ?? []) {
        final nombre = _texto(detalle['servicios']?['nombre']);
        if (nombre != null) servicios.add(nombre);
      }
    }

    final perfil = _perfil(json['perfil_cliente_negocio']);

    return ClienteModel(
      idUsuario: json['id_usuario'] as int,
      nombre: _texto(json['nombreUser']) ?? 'Sin nombre',
      telefono: _texto(json['telefonoUser']) ?? '',
      correo: _texto(json['correoUser']) ?? '',
      foto: _foto(json['foto']),
      totalCitas: citas.length,
      totalVisitas: totalVisitas,
      ultimaVisita: ultimaVisita,
      primeraVisita: primeraVisita,
      totalInvertido: totalInvertido,
      serviciosRecibidos: servicios.toList(),
      alergias: _texto(perfil?['alergias']),
      preferencias: _texto(perfil?['preferencias']),
      observaciones: _texto(perfil?['observaciones']),
    );
  }

  /// Supabase devuelve una lista o un objeto según las claves de la tabla.
  /// Si hubiera fichas duplicadas, vale la más reciente.
  static Map<String, dynamic>? _perfil(dynamic valor) {
    if (valor is Map<String, dynamic>) return valor;
    if (valor is! List || valor.isEmpty) return null;
    final fichas = List<Map<String, dynamic>>.from(valor)
      ..sort(
        (a, b) => (b['updated_at']?.toString() ?? '').compareTo(
          a['updated_at']?.toString() ?? '',
        ),
      );
    return fichas.first;
  }

  static String? _texto(dynamic valor) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  static String? _foto(dynamic valor) {
    final url = _texto(valor);
    return url != null && url.startsWith('http') ? url : null;
  }
}
