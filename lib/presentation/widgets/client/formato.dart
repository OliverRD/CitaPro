const _dias = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Fecha y hora actuales en República Dominicana (UTC-4 todo el año), que es
/// la zona horaria de las citas aunque el teléfono esté en otra.
DateTime ahoraEnRD() =>
    DateTime.now().toUtc().subtract(const Duration(hours: 4));

/// AAAA-MM-DD, como se guarda en la base de datos.
String fechaIso(DateTime fecha) => fecha.toIso8601String().substring(0, 10);

/// RD$ 1,500 (con centavos solo si los hay).
String formatoPrecio(num precio) {
  final fijo = precio.toStringAsFixed(2);
  final entero = fijo
      .substring(0, fijo.length - 3)
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  final centavos = fijo.substring(fijo.length - 3);
  return 'RD\$ $entero${centavos == '.00' ? '' : centavos}';
}

/// "Hoy", "Mañana", "vie 8 ene" o "vie 8 ene 2027" si es de otro año.
String formatoFecha(String iso) {
  final fecha = DateTime.tryParse(iso);
  if (fecha == null) return iso;
  final hoy = ahoraEnRD();
  final dia = DateTime.utc(fecha.year, fecha.month, fecha.day);
  final diferencia = dia
      .difference(DateTime.utc(hoy.year, hoy.month, hoy.day))
      .inDays;
  if (diferencia == 0) return 'Hoy';
  if (diferencia == 1) return 'Mañana';
  final texto =
      '${_dias[fecha.weekday - 1]} ${fecha.day} ${_meses[fecha.month - 1]}';
  return fecha.year == hoy.year ? texto : '$texto ${fecha.year}';
}

/// "3:30 p. m." a partir de HH:MM.
String formatoHora(String hora) {
  final partes = hora.split(':');
  final h = int.tryParse(partes.first);
  if (h == null || partes.length < 2) return hora;
  return '${h % 12 == 0 ? 12 : h % 12}:${partes[1]} ${h < 12 ? 'a. m.' : 'p. m.'}';
}

String formatoFechaHora(String fecha, String hora) => hora.isEmpty
    ? formatoFecha(fecha)
    : '${formatoFecha(fecha)}, ${formatoHora(hora)}';
