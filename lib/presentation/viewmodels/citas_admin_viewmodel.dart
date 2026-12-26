import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/domain/repositories/i_citas_admin_repository.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/data/repositories/citas_admin_repository.dart';

enum ResultadoAccion {
  ok,

  /// Otra persona cambió la cita antes; la lista ya está actualizada.
  cambiada,
  error,

  /// Ya hay una acción en marcha sobre la misma cita.
  ocupada,
}

class CitasAdminViewModel extends ChangeNotifier {
  final ICitasAdminRepository _repository;

  CitasAdminViewModel({ICitasAdminRepository? repository})
    : _repository = repository ?? CitasAdminRepository();

  /// Se llama cuando cambia el estado de una cita, para refrescar las pantallas
  /// que muestran los mismos datos.
  VoidCallback? onCambio;

  static const filtros = [
    'todas',
    'pendiente',
    'confirmada',
    'en_curso',
    'completada',
    'rechazada',
    'cancelada',
  ];

  List<CitaAdminEntity> _todas = [];
  int? _idNegocio;
  bool _cargado = false;
  bool _cargando = false;
  int _peticion = 0;
  bool _disposed = false;

  String filtroActual = 'todas';

  /// Fallo al cargar la lista. Si ya había datos, se conservan.
  String? error;
  String? _avisoAutomatico;

  final Set<int> _enAccion = {};

  int? _idDetalle;
  CitaAdminEntity? _detalle;
  int _peticionDetalle = 0;
  bool errorDetalle = false;

  Timer? _timer;
  bool _revisando = false;
  final Set<int> _noFinalizables = {};

  /// Solo en la primera carga; los refrescos mantienen la lista en pantalla.
  bool get isLoading => !_cargado && error == null;
  bool get cargado => _cargado;
  String? get aviso => error ?? _avisoAutomatico;
  CitaAdminEntity? get citaSeleccionada => _detalle;
  bool enAccion(int idCita) => _enAccion.contains(idCita);

  // LISTAS

  /// Citas del filtro actual: primero hoy y lo que viene, después lo anterior,
  /// de lo más reciente a lo más antiguo. Dentro del día, por hora.
  List<CitaAdminEntity> get citas {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    return _todas
        .where((c) => filtroActual == 'todas' || c.estado == filtroActual)
        .toList()
      ..sort((a, b) {
        final aPasada = a.fechaCita.isBefore(hoy);
        if (aPasada != b.fechaCita.isBefore(hoy)) return aPasada ? 1 : -1;
        final porFecha = a.fechaCita.compareTo(b.fechaCita);
        if (porFecha != 0) return aPasada ? -porFecha : porFecha;
        return _porInicio(a, b);
      });
  }

  int contar(String filtro) => filtro == 'todas'
      ? _todas.length
      : _todas.where((c) => c.estado == filtro).length;

  List<CitaAdminEntity> requierenAccion(DateTime ahora) =>
      _todas.where((c) => c.requiereAccionEn(ahora)).toList()..sort(_porInicio);

  int pendientesDeOtrosDias(DateTime ahora) =>
      _todas.where((c) => c.estado == 'pendiente' && !c.esDelDia(ahora)).length;

  /// Confirmadas de días pasados que nadie inició ni cerró.
  int confirmadasSinCerrar(DateTime ahora) => _todas
      .where(
        (c) =>
            c.estado == 'confirmada' &&
            !c.esDelDia(ahora) &&
            c.fechaCita.isBefore(ahora),
      )
      .length;

  int citasDelDia(DateTime dia) => _todas
      .where(
        (c) =>
            c.esDelDia(dia) &&
            c.estado != 'cancelada' &&
            c.estado != 'rechazada',
      )
      .length;

  static int _porInicio(CitaAdminEntity a, CitaAdminEntity b) {
    final porHora = a.inicioProgramado.compareTo(b.inicioProgramado);
    return porHora != 0 ? porHora : a.idCita.compareTo(b.idCita);
  }

  // CARGA

  Future<void> cargarCitas(int idNegocio) async {
    final peticion = ++_peticion;
    if (_idNegocio != idNegocio) {
      _idNegocio = idNegocio;
      _todas = [];
      _cargado = false;
    }
    _cargando = true;
    error = null;
    notifyListeners();

    try {
      // Se cargan todas y se filtran en memoria: cambiar de filtro es inmediato
      // y no puede llegar tarde la respuesta de un filtro anterior.
      final citas = await _repository.getCitas(idNegocio);
      if (peticion != _peticion || _disposed) return;
      _todas = citas;
      _cargado = true;
    } catch (e) {
      debugPrint('Citas: $e');
      if (peticion != _peticion || _disposed) return;
      error = 'No pudimos actualizar las citas. Revisa tu conexión.';
    }
    _cargando = false;
    notifyListeners();

    if (_cargado) {
      _iniciarTimerAutomatico();
      unawaited(_finalizarVencidas());
    }
  }

  void cambiarFiltro(String filtro) {
    if (filtro == filtroActual) return;
    filtroActual = filtro;
    notifyListeners();
  }

  Future<void> cargarDetalle(int idCita) async {
    final peticion = ++_peticionDetalle;
    if (_idDetalle != idCita) {
      _idDetalle = idCita;
      _detalle = _buscar(idCita);
    }
    errorDetalle = false;
    notifyListeners();

    try {
      final cita = await _repository.getDetalleCita(idCita);
      if (peticion != _peticionDetalle || _disposed) return;
      final antes = _buscar(idCita)?.estado;
      _reemplazar(cita);
      if (antes != null && antes != cita.estado) onCambio?.call();
    } catch (e) {
      debugPrint('Detalle de la cita: $e');
      if (peticion != _peticionDetalle || _disposed) return;
      errorDetalle = true;
    }
    notifyListeners();
  }

  // ACCIONES

  Future<ResultadoAccion> confirmarCita(int idCita) =>
      _ejecutarAccion(idCita, () => _repository.confirmarCita(idCita));

  Future<ResultadoAccion> rechazarCita(int idCita, String motivo) =>
      _ejecutarAccion(idCita, () => _repository.rechazarCita(idCita, motivo));

  Future<ResultadoAccion> iniciarCita(int idCita) =>
      _ejecutarAccion(idCita, () => _repository.iniciarCita(idCita));

  Future<ResultadoAccion> finalizarCita(int idCita) =>
      _ejecutarAccion(idCita, () => _repository.finalizarCita(idCita));

  Future<ResultadoAccion> _ejecutarAccion(
    int idCita,
    Future<CitaAdminEntity?> Function() accion,
  ) async {
    if (!_enAccion.add(idCita)) return ResultadoAccion.ocupada;
    notifyListeners();

    try {
      final actualizada = await accion();
      if (actualizada != null) {
        _aplicarCambio(actualizada);
        return ResultadoAccion.ok;
      }

      // Ninguna fila actualizada: o cambió antes, o no hay permiso.
      final antes = _buscar(idCita)?.estado ?? _detalle?.estado;
      final actual = await _repository.getDetalleCita(idCita);
      if (actual.estado == antes) return ResultadoAccion.error;
      _aplicarCambio(actual);
      if (_idNegocio case final id? when !_disposed) await cargarCitas(id);
      return ResultadoAccion.cambiada;
    } catch (e) {
      debugPrint('Acción sobre la cita: $e');
      return ResultadoAccion.error;
    } finally {
      _enAccion.remove(idCita);
      notifyListeners();
    }
  }

  CitaAdminEntity? _buscar(int idCita) {
    for (final c in _todas) {
      if (c.idCita == idCita) return c;
    }
    return null;
  }

  void _reemplazar(CitaAdminEntity cita) {
    _todas = [for (final c in _todas) c.idCita == cita.idCita ? cita : c];
    if (_idDetalle == cita.idCita) _detalle = cita;
  }

  void _aplicarCambio(CitaAdminEntity cita) {
    if (_disposed) return;
    _reemplazar(cita);
    // Descarta lecturas iniciadas antes del cambio: traerían el estado viejo.
    if (_idDetalle == cita.idCita) _peticionDetalle++;
    if (_cargando) unawaited(cargarCitas(_idNegocio!));
    notifyListeners();
    onCambio?.call();
  }

  // CIERRE AUTOMÁTICO

  /// Revisa cada minuto si alguna cita en curso ya debía terminar. Limitación
  /// conocida: solo funciona con la app abierta.
  void _iniciarTimerAutomatico() {
    _timer ??= Timer.periodic(const Duration(minutes: 1), (_) {
      notifyListeners(); // «Requieren acción» depende de la hora.
      unawaited(_finalizarVencidas());
    });
  }

  Future<void> _finalizarVencidas() async {
    if (_revisando || _disposed) return;
    final vencidas = _todas
        .where(
          (c) =>
              c.debeFinalizarAutomaticamente &&
              !_noFinalizables.contains(c.idCita),
        )
        .toList();
    if (vencidas.isEmpty && _avisoAutomatico == null) return;

    _revisando = true;
    var fallo = false;
    var recargar = false;
    for (final cita in vencidas) {
      if (_disposed) return;
      if (!_enAccion.add(cita.idCita)) continue;
      try {
        final cerrada = await _repository.finalizarCita(
          cita.idCita,
          fin: cita.finEsperado,
        );
        if (cerrada != null) {
          _aplicarCambio(cerrada);
        } else {
          // Ya cambió en otro dispositivo: no se reintenta cada minuto.
          _noFinalizables.add(cita.idCita);
          recargar = true;
        }
      } catch (e) {
        debugPrint('Cierre automático: $e');
        fallo = true;
      } finally {
        _enAccion.remove(cita.idCita);
      }
    }
    _avisoAutomatico = fallo
        ? 'No pudimos finalizar una cita en curso. Lo intentaremos de nuevo en un minuto.'
        : null;
    _revisando = false;
    notifyListeners();
    if (recargar && !_disposed) {
      await cargarCitas(_idNegocio!);
      onCambio?.call();
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
