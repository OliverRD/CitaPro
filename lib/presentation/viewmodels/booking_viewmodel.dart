import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/booking_model.dart';
import '../widgets/client/formato.dart';

class BookingViewModel extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<Booking> upcomingBookings = [];
  List<Booking> pastBookings = [];
  bool isLoading = false;
  String? error;
  int _cargaCitas = 0;
  String? _authId;

  List<Map<String, dynamic>> serviciosDisponibles = [];
  List<Map<String, dynamic>> profesionalesDisponibles = [];

  List<Map<String, dynamic>> serviciosSeleccionados = [];
  Map<String, dynamic>? profesionalSeleccionado;
  DateTime? fechaSeleccionada;
  TimeOfDay? horaSeleccionada;

  bool isLoadingServicios = false;
  bool isLoadingProfesionales = false;
  String? errorServicios;
  String? errorProfesionales;
  int _cargaServicios = 0;
  int _cargaProfesionales = 0;
  bool isGuardando = false;
  String? errorFormulario;

  bool profesionalOcupado = false;
  bool isValidando = false;

  // true solo si el servidor confirmó que el horario elegido está libre
  bool disponibilidadVerificada = false;
  int _validacionActual = 0;

  // true si la comprobación falló (sin conexión, por ejemplo) y cabe repetirla
  bool validacionFallida = false;

  bool isCancelando = false;
  String? errorCancelacion;

  Future<void> cargarMisCitas() async {
    final carga = ++_cargaCitas;
    final user = _supabase.auth.currentUser;
    if (user?.id != _authId) {
      // Otra persona inició sesión: no mostrar las citas de la anterior.
      _authId = user?.id;
      upcomingBookings = [];
      pastBookings = [];
    }
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      if (user == null) throw Exception('No hay sesión activa');

      final usuarioRes = await _supabase
          .from('usuarios')
          .select('id_usuario')
          .eq('auth_id', user.id)
          .single();
      final idUsuario = usuarioRes['id_usuario'] as int;

      final res = await _supabase
          .from('citas')
          .select('''
            id_cita, id_negocio, id_profesional, fecha_cita, hora, estado, total,
            negocio(nombre),
            profesionales(usuarios(nombreUser)),
            detalle_cita(servicios(id_servicio, nombre))
          ''')
          .eq('id_userCliente', idUsuario)
          .order('fecha_cita', ascending: true)
          .order('hora', ascending: true);
      if (carga != _cargaCitas) return;

      final hoy = fechaIso(ahoraEnRD());
      final todas = res.map(Booking.fromJson).toList();
      upcomingBookings = todas.where((b) => !b.enHistorial(hoy)).toList();
      pastBookings = todas.where((b) => b.enHistorial(hoy)).toList();
    } catch (e) {
      if (carga != _cargaCitas) return;
      error = 'No pudimos cargar tus citas.';
      debugPrint('Error cargando citas: $e');
    }
    isLoading = false;
    notifyListeners();
  }

  /// Empieza una reserva desde cero en [idNegocio].
  Future<void> prepararReserva(int idNegocio) async {
    _limpiarFormulario();
    await Future.wait([
      cargarServicios(idNegocio),
      cargarProfesionales(idNegocio),
    ]);
  }

  Future<void> cargarServicios(int idNegocio) async {
    final carga = ++_cargaServicios;
    isLoadingServicios = true;
    errorServicios = null;
    serviciosDisponibles = []; // nunca los de otro negocio
    serviciosSeleccionados = [];
    validarDisponibilidad();

    try {
      final res = await _supabase
          .from('servicios')
          .select('id_servicio, nombre, precio, duracion')
          .eq('id_negocio', idNegocio)
          .eq('activo', true);
      if (carga != _cargaServicios) return;
      serviciosDisponibles = res;
    } catch (e) {
      if (carga != _cargaServicios) return;
      errorServicios = 'No pudimos cargar los servicios.';
      debugPrint('Error cargando servicios: $e');
    }
    isLoadingServicios = false;
    notifyListeners();
  }

  Future<void> cargarProfesionales(int idNegocio) async {
    final carga = ++_cargaProfesionales;
    isLoadingProfesionales = true;
    errorProfesionales = null;
    profesionalesDisponibles = [];
    profesionalSeleccionado = null;
    validarDisponibilidad();

    try {
      final res = await _supabase
          .from('profesionales')
          .select('id_profesional, especialidad, usuarios(nombreUser)')
          .eq('id_negocio', idNegocio);
      if (carga != _cargaProfesionales) return;
      profesionalesDisponibles = res;
    } catch (e) {
      if (carga != _cargaProfesionales) return;
      errorProfesionales = 'No pudimos cargar los profesionales.';
      debugPrint('Error cargando profesionales: $e');
    }
    isLoadingProfesionales = false;
    notifyListeners();
  }

  void toggleServicio(Map<String, dynamic> servicio) {
    final id = servicio['id_servicio'] as int;
    final existe = serviciosSeleccionados.any((s) => s['id_servicio'] == id);
    if (existe) {
      serviciosSeleccionados.removeWhere((s) => s['id_servicio'] == id);
    } else {
      serviciosSeleccionados.add(servicio);
    }
    notifyListeners();
    validarDisponibilidad(); // cambia la duración total
  }

  double get totalCalculado => serviciosSeleccionados.fold(
    0,
    (sum, s) => sum + ((s['precio'] as num?)?.toDouble() ?? 0),
  );

  int get duracionTotal => serviciosSeleccionados.fold(
    0,
    (sum, s) => sum + (s['duracion'] as int? ?? 30),
  );

  void seleccionarProfesional(Map<String, dynamic> profesional) {
    profesionalSeleccionado = profesional;
    notifyListeners();
    validarDisponibilidad();
  }

  void seleccionarFecha(DateTime fecha) {
    fechaSeleccionada = fecha;
    notifyListeners();
    validarDisponibilidad();
  }

  void seleccionarHora(TimeOfDay hora) {
    horaSeleccionada = hora;
    notifyListeners();
    validarDisponibilidad();
  }

  String get _fechaStr => fechaIso(fechaSeleccionada!);

  String get _horaStr =>
      '${horaSeleccionada!.hour.toString().padLeft(2, '0')}:'
      '${horaSeleccionada!.minute.toString().padLeft(2, '0')}:00';

  bool get _horaPasada {
    final f = fechaSeleccionada!, h = horaSeleccionada!;
    return DateTime.utc(
      f.year,
      f.month,
      f.day,
      h.hour,
      h.minute,
    ).isBefore(ahoraEnRD());
  }

  Future<void> validarDisponibilidad() async {
    // Descarta la respuesta de cualquier validación anterior aún en curso
    final validacion = ++_validacionActual;
    disponibilidadVerificada = false;
    profesionalOcupado = false;
    validacionFallida = false;
    errorFormulario = null;
    if (fechaSeleccionada != null && horaSeleccionada != null && _horaPasada) {
      isValidando = false;
      errorFormulario = 'Esa hora ya pasó. Elige otra.';
      notifyListeners();
      return;
    }
    isValidando =
        serviciosSeleccionados.isNotEmpty &&
        profesionalSeleccionado != null &&
        fechaSeleccionada != null &&
        horaSeleccionada != null;
    notifyListeners();
    if (!isValidando) return;

    try {
      final libre = await _supabase.rpc<bool>(
        'profesional_disponible',
        params: {
          'p_id_profesional': profesionalSeleccionado!['id_profesional'],
          'p_fecha': _fechaStr,
          'p_hora': _horaStr,
          'p_duracion': duracionTotal,
        },
      );
      if (validacion != _validacionActual) return;
      disponibilidadVerificada = libre;
      profesionalOcupado = !libre;
    } catch (e) {
      if (validacion != _validacionActual) return;
      validacionFallida = true;
      errorFormulario = 'No pudimos comprobar el horario.';
      debugPrint('Error validando disponibilidad: $e');
    }
    isValidando = false;
    notifyListeners();
  }

  bool get formularioValido =>
      serviciosSeleccionados.isNotEmpty &&
      profesionalSeleccionado != null &&
      fechaSeleccionada != null &&
      horaSeleccionada != null &&
      disponibilidadVerificada;

  // Cambiado de bool a Booking? para capturar los datos antes de eliminarlos del formulario
  Future<Booking?> guardarCita(int idNegocio, String nombreNegocio) async {
    if (!formularioValido || isGuardando) return null;

    isGuardando = true;
    errorFormulario = null;
    notifyListeners();

    try {
      final fechaStr = _fechaStr;
      final horaStr = _horaStr;
      final profesional = profesionalSeleccionado!;
      final servicios = List.of(serviciosSeleccionados);
      final idProfesional = profesional['id_profesional'] as int;
      final total = totalCalculado;

      // El servidor comprueba el hueco, calcula el total y guarda la cita con
      // sus servicios en una sola transacción.
      final cita = await _supabase.rpc<Map<String, dynamic>>(
        'crear_cita',
        params: {
          'p_id_negocio': idNegocio,
          'p_id_profesional': idProfesional,
          'p_fecha': fechaStr,
          'p_hora': horaStr,
          'p_servicios': servicios.map((s) => s['id_servicio']).toList(),
        },
      );

      final nuevaCitaResp = Booking(
        businessName: nombreNegocio,
        serviceName: servicios.map((s) => s['nombre']).join(', '),
        date: fechaStr,
        time: horaStr.substring(0, 5),
        status: 'pendiente',
        idCita: cita['id_cita'] as int,
        idNegocio: idNegocio,
        idServicio: servicios.first['id_servicio'] as int,
        idProfesional: idProfesional,
        nombreProfesional:
            profesional['usuarios']?['nombreUser'] as String? ?? 'Profesional',
        total: (cita['total'] as num?)?.toDouble() ?? total,
      );

      _limpiarFormulario();
      await cargarMisCitas();

      return nuevaCitaResp;
    } on PostgrestException catch (e) {
      // CP001: otro cliente ocupó el horario; CPxxx: mensajes de crear_cita
      final esDeReserva = e.code?.startsWith('CP') ?? false;
      if (e.code == 'CP001') {
        profesionalOcupado = true;
        disponibilidadVerificada = false;
      }
      errorFormulario = esDeReserva
          ? e.message
          : 'No se pudo guardar la cita. Inténtalo de nuevo.';
      debugPrint('Error guardando cita: $e');
      return null;
    } catch (e) {
      errorFormulario = 'No se pudo guardar la cita. Inténtalo de nuevo.';
      debugPrint('Error guardando cita: $e');
      return null;
    } finally {
      isGuardando = false;
      notifyListeners();
    }
  }

  /// Cancela una cita pendiente o confirmada. Si devuelve false, el motivo
  /// está en [errorCancelacion].
  Future<bool> cancelarCitaConMotivo(int idCita, String motivo) async {
    if (isCancelando) return false;
    isCancelando = true;
    errorCancelacion = null;
    notifyListeners();

    var cancelada = false;
    try {
      final filas = await _supabase
          .from('citas')
          .update({'estado': 'cancelada', 'motivo_cancelacion': motivo})
          .eq('id_cita', idCita)
          .inFilter('estado', Booking.estadosCancelables.toList())
          .select('id_cita');
      cancelada = filas.isNotEmpty;
      if (!cancelada) {
        errorCancelacion =
            'Esta cita ya no se puede cancelar porque su estado cambió. '
            'Revísala en Mis citas.';
      }
      await cargarMisCitas();
    } catch (e) {
      errorCancelacion =
          'No pudimos cancelar la cita. Revisa tu conexión e inténtalo de nuevo.';
      debugPrint('Error cancelando cita: $e');
    }
    isCancelando = false;
    notifyListeners();
    return cancelada;
  }

  void _limpiarFormulario() {
    _validacionActual++; // descarta una validación en curso
    isValidando = false;
    validacionFallida = false;
    serviciosSeleccionados = [];
    profesionalSeleccionado = null;
    fechaSeleccionada = null;
    horaSeleccionada = null;
    errorFormulario = null;
    profesionalOcupado = false;
    disponibilidadVerificada = false;
  }
}
