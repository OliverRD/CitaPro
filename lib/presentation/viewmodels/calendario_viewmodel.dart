import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/domain/repositories/i_calendario_repository.dart';
import 'package:flutter_application_1/domain/usecases/calendario_entity.dart';
import 'package:flutter_application_1/data/repositories/calendario_repository.dart';

class CalendarioViewModel extends ChangeNotifier {
  final ICalendarioRepository _repository;

  CalendarioViewModel({ICalendarioRepository? repository})
    : _repository = repository ?? CalendarioRepository();

  DateTime fechaSeleccionada = _soloFecha(DateTime.now());

  /// Citas de [fechaSeleccionada], ordenadas por hora.
  List<CalendarioCitaEntity> citas = [];

  /// Muestra el mes completo en lugar de la semana.
  bool vistaMes = false;
  String? error;

  DateTime? _fechaCargada;
  int? _idNegocio;
  int _peticion = 0;
  bool _disposed = false;

  bool get cargado => _fechaCargada == fechaSeleccionada;

  /// Solo mientras no hay datos del día elegido; los refrescos no la activan.
  bool get isLoading => !cargado && error == null;

  static DateTime _soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> cargarCitas(int idNegocio) async {
    final peticion = ++_peticion;
    final fecha = fechaSeleccionada;
    _idNegocio = idNegocio;
    error = null;
    notifyListeners();

    try {
      final res = await _repository.getCitasPorFecha(
        idNegocio,
        fecha.toIso8601String().substring(0, 10),
      );
      // Si mientras tanto se eligió otro día, esta respuesta ya no sirve.
      if (peticion != _peticion || _disposed) return;
      citas = res;
      _fechaCargada = fecha;
    } catch (e) {
      debugPrint('Calendario: $e');
      if (peticion != _peticion || _disposed) return;
      error = 'No pudimos actualizar el calendario. Revisa tu conexión.';
    }
    notifyListeners();
  }

  /// Vuelve a pedir el día visible, si el calendario ya se abrió.
  void refrescar() {
    if (_idNegocio case final id?) cargarCitas(id);
  }

  void cambiarFecha(DateTime fecha, int idNegocio) {
    final nueva = _soloFecha(fecha);
    if (nueva == fechaSeleccionada && cargado) return;
    fechaSeleccionada = nueva;
    cargarCitas(idNegocio);
  }

  void alternarVista() {
    vistaMes = !vistaMes;
    notifyListeners();
  }

  void semanaAnterior(int idNegocio) => _moverDias(-7, idNegocio);
  void semanaSiguiente(int idNegocio) => _moverDias(7, idNegocio);
  void mesAnterior(int idNegocio) => _moverMes(-1, idNegocio);
  void mesSiguiente(int idNegocio) => _moverMes(1, idNegocio);

  void _moverDias(int dias, int idNegocio) {
    final f = fechaSeleccionada;
    cambiarFecha(DateTime(f.year, f.month, f.day + dias), idNegocio);
  }

  void _moverMes(int meses, int idNegocio) {
    final f = fechaSeleccionada;
    final primero = DateTime(f.year, f.month + meses);
    final hoy = DateTime.now();
    final esMesActual = primero.year == hoy.year && primero.month == hoy.month;
    cambiarFecha(esMesActual ? hoy : primero, idNegocio);
  }

  /// Semanas (de lunes a domingo) visibles: una, o las del mes completo.
  List<List<DateTime>> get semanas {
    final f = fechaSeleccionada;
    final primero = vistaMes ? DateTime(f.year, f.month) : f;
    final ultimo = vistaMes ? DateTime(f.year, f.month + 1, 0) : f;
    var lunes = _soloFecha(
      primero,
    ).subtract(Duration(days: primero.weekday - 1));
    lunes = _soloFecha(lunes);
    final resultado = <List<DateTime>>[];
    while (!lunes.isAfter(ultimo)) {
      final inicio = lunes;
      resultado.add([
        for (var i = 0; i < 7; i++)
          DateTime(inicio.year, inicio.month, inicio.day + i),
      ]);
      lunes = DateTime(inicio.year, inicio.month, inicio.day + 7);
    }
    return resultado;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
