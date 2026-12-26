/// Formatos de fecha, hora y precio de las pantallas del administrador.
library;

const _dias = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String _mayuscula(String s) => s[0].toUpperCase() + s.substring(1);

/// «Diciembre 2026»
String formatMes(DateTime f) => '${_mayuscula(_meses[f.month - 1])} ${f.year}';

/// «Viernes, 25 de diciembre»; añade el año si no es el actual.
String formatFecha(DateTime f) {
  final anio = f.year == DateTime.now().year ? '' : ' de ${f.year}';
  return '${_mayuscula(_dias[f.weekday - 1])}, ${f.day} de '
      '${_meses[f.month - 1]}$anio';
}

/// Como [formatFecha], con «Hoy», «Mañana» o «Ayer» cuando corresponde.
String formatFechaRelativa(DateTime f) {
  final hoy = DateTime.now();
  bool es(int dias) =>
      DateTime(hoy.year, hoy.month, hoy.day + dias) ==
      DateTime(f.year, f.month, f.day);
  final corta = '${f.day} de ${_meses[f.month - 1]}';
  if (es(0)) return 'Hoy, $corta';
  if (es(1)) return 'Mañana, $corta';
  if (es(-1)) return 'Ayer, $corta';
  return formatFecha(f);
}

/// «14:30» → «2:30 p. m.», con espacios que no se parten entre líneas.
String formatHora(String hora) {
  final partes = hora.split(':');
  final h = int.tryParse(partes.first);
  if (h == null || partes.length < 2) return hora;
  return '${h % 12 == 0 ? 12 : h % 12}:${partes[1]}'
      '\u00A0${h % 24 < 12 ? 'a' : 'p'}.\u00A0m.';
}

String formatHoraDe(DateTime t) =>
    formatHora('${t.hour}:${t.minute.toString().padLeft(2, '0')}');

/// «45 min», «1 h» o «1 h 30 min».
String formatDuracion(int minutos) {
  final h = minutos ~/ 60;
  final m = minutos % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// «RD$ 1,500»; los centavos solo aparecen si los hay.
String formatPrecio(double monto) {
  final conCentavos = monto != monto.roundToDouble();
  final partes = monto.toStringAsFixed(conCentavos ? 2 : 0).split('.');
  final miles = partes.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return 'RD\$\u00A0$miles${conCentavos ? '.${partes[1]}' : ''}';
}

/// «1 cita», «3 citas».
String contarCitas(int n) => n == 1 ? '1 cita' : '$n citas';
