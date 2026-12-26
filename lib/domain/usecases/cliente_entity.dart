class ClienteEntity {
  final int idUsuario;
  final String nombre;
  final String telefono;
  final String correo;
  final String? foto;

  /// Todas las citas, incluidas las pendientes y las canceladas.
  final int totalCitas;

  /// Solo las citas en curso o completadas.
  final int totalVisitas;
  final DateTime? ultimaVisita;
  final DateTime? primeraVisita;
  final double totalInvertido;
  final List<String> serviciosRecibidos;
  final String? alergias;
  final String? preferencias;
  final String? observaciones;

  const ClienteEntity({
    required this.idUsuario,
    required this.nombre,
    required this.telefono,
    required this.correo,
    this.foto,
    required this.totalCitas,
    this.totalVisitas = 0,
    this.ultimaVisita,
    this.primeraVisita,
    required this.totalInvertido,
    required this.serviciosRecibidos,
    this.alergias,
    this.preferencias,
    this.observaciones,
  });

  String get etiqueta => etiquetaEn(DateTime.now());

  /// 'nuevo' (primera visita en los últimos 30 días), 'frecuente' (más de 6
  /// visitas) o vacío.
  String etiquetaEn(DateTime ahora) {
    final primera = primeraVisita;
    if (primera != null &&
        primera.isAfter(ahora.subtract(const Duration(days: 30)))) {
      return 'nuevo';
    }
    return totalVisitas > 6 ? 'frecuente' : '';
  }

  /// Busca por nombre, correo o teléfono, sin distinguir tildes ni mayúsculas.
  bool coincideCon(String busqueda) {
    final palabras = normalizarTexto(busqueda).split(RegExp(r'\s+'))
      ..removeWhere((p) => p.isEmpty);
    if (palabras.isEmpty) return true;

    final texto = normalizarTexto('$nombre $correo');
    if (palabras.every(texto.contains)) return true;

    if (!RegExp(r'^[\d\s()+.-]+$').hasMatch(busqueda)) return false;
    final digitos = _soloDigitos(busqueda);
    return digitos.isNotEmpty && _soloDigitos(telefono).contains(digitos);
  }

  /// Copia con las tres notas reemplazadas (también si son null).
  ClienteEntity conNotas({
    required String? alergias,
    required String? preferencias,
    required String? observaciones,
  }) => ClienteEntity(
    idUsuario: idUsuario,
    nombre: nombre,
    telefono: telefono,
    correo: correo,
    foto: foto,
    totalCitas: totalCitas,
    totalVisitas: totalVisitas,
    ultimaVisita: ultimaVisita,
    primeraVisita: primeraVisita,
    totalInvertido: totalInvertido,
    serviciosRecibidos: serviciosRecibidos,
    alergias: alergias,
    preferencias: preferencias,
    observaciones: observaciones,
  );

  static String _soloDigitos(String s) => s.replaceAll(RegExp(r'\D'), '');
}

class EstadisticasClientesEntity {
  final int totalAtendidos;
  final int clientesNuevos;
  final int clientesFrecuentes;

  const EstadisticasClientesEntity({
    required this.totalAtendidos,
    required this.clientesNuevos,
    required this.clientesFrecuentes,
  });

  /// Usa las mismas reglas que la etiqueta de cada cliente, para que los
  /// totales siempre coincidan con la lista.
  factory EstadisticasClientesEntity.desde(
    Iterable<ClienteEntity> clientes, {
    DateTime? ahora,
  }) {
    final momento = ahora ?? DateTime.now();
    final etiquetas = clientes.map((c) => c.etiquetaEn(momento)).toList();
    return EstadisticasClientesEntity(
      totalAtendidos: clientes.where((c) => c.totalVisitas > 0).length,
      clientesNuevos: etiquetas.where((e) => e == 'nuevo').length,
      clientesFrecuentes: etiquetas.where((e) => e == 'frecuente').length,
    );
  }
}

/// Minúsculas, sin tildes y sin espacios en los extremos.
String normalizarTexto(String texto) {
  const con = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const sin = 'aaaaaeeeeiiiiooooouuuunc';
  final limpio = StringBuffer();
  for (final letra in texto.trim().toLowerCase().split('')) {
    final i = con.indexOf(letra);
    limpio.write(i < 0 ? letra : sin[i]);
  }
  // Tildes escritas como carácter aparte (texto Unicode descompuesto).
  return limpio.toString().replaceAll(RegExp('[\u0300-\u036f]'), '');
}
