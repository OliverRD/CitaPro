import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/booking_model.dart';

class BookingViewModel extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<Booking> upcomingBookings = [];
  List<Booking> pastBookings = [];
  bool isLoading = false;
  String? error;

  List<Map<String, dynamic>> serviciosDisponibles = [];
  List<Map<String, dynamic>> profesionalesDisponibles = [];

  List<Map<String, dynamic>> serviciosSeleccionados = [];
  Map<String, dynamic>? profesionalSeleccionado;
  DateTime? fechaSeleccionada;
  TimeOfDay? horaSeleccionada;

  bool isLoadingServicios = false;
  bool isLoadingProfesionales = false;
  bool isGuardando = false;
  String? errorFormulario;

  bool profesionalOcupado = false;
  bool isValidando = false;

  // true solo si el servidor confirmó que el horario elegido está libre
  bool disponibilidadVerificada = false;
  int _validacionActual = 0;

  Future<void> cargarMisCitas() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('No hay sesión activa');

      final usuarioRes = await _supabase
          .from('usuarios')
          .select('id_usuario')
          .eq('auth_id', user.id)
          .single();
      final idUsuario = usuarioRes['id_usuario'] as int;

      final hoy = DateTime.now().toIso8601String().substring(0, 10);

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

      final todas = (res as List).map((j) => Booking.fromJson(j)).toList();

      upcomingBookings = todas
          .where(
            (b) =>
                b.date.compareTo(hoy) >= 0 &&
                ['pendiente', 'confirmada', 'en_curso'].contains(b.status),
          )
          .toList();

      pastBookings = todas
          .where(
            (b) =>
                b.date.compareTo(hoy) < 0 ||
                ['completada', 'cancelada', 'rechazada'].contains(b.status),
          )
          .toList();
    } catch (e) {
      error = 'Error al cargar citas: $e';
      print('BookingViewModel: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> cargarServicios(int idNegocio) async {
    isLoadingServicios = true;
    serviciosSeleccionados.clear();
    validarDisponibilidad();
    notifyListeners();

    try {
      final res = await _supabase
          .from('servicios')
          .select('id_servicio, nombre, precio, duracion')
          .eq('id_negocio', idNegocio)
          .eq('activo', true);
      serviciosDisponibles = List<Map<String, dynamic>>.from(res);
    } catch (e) {
      print('Error cargando servicios: $e');
    } finally {
      isLoadingServicios = false;
      notifyListeners();
    }
  }

  Future<void> cargarProfesionales(int idNegocio) async {
    isLoadingProfesionales = true;
    profesionalSeleccionado = null;
    validarDisponibilidad();
    notifyListeners();

    try {
      final res = await _supabase
          .from('profesionales')
          .select('id_profesional, especialidad, usuarios(nombreUser)')
          .eq('id_negocio', idNegocio);
      profesionalesDisponibles = List<Map<String, dynamic>>.from(res);
    } catch (e) {
      print('Error cargando profesionales: $e');
    } finally {
      isLoadingProfesionales = false;
      notifyListeners();
    }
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
    (sum, s) => sum + (s['precio'] as num).toDouble(),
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

  String get _fechaStr => fechaSeleccionada!.toIso8601String().substring(0, 10);

  String get _horaStr =>
      '${horaSeleccionada!.hour.toString().padLeft(2, '0')}:'
      '${horaSeleccionada!.minute.toString().padLeft(2, '0')}:00';

  Future<void> validarDisponibilidad() async {
    // Descarta la respuesta de cualquier validación anterior aún en curso
    final validacion = ++_validacionActual;
    disponibilidadVerificada = false;
    profesionalOcupado = false;
    errorFormulario = null;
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
      errorFormulario =
          'No se pudo comprobar el horario. Vuelve a seleccionar la hora.';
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
      final idProfesional = profesionalSeleccionado!['id_profesional'] as int;

      // El servidor comprueba el hueco, calcula el total y guarda la cita con
      // sus servicios en una sola transacción.
      final cita = await _supabase.rpc<Map<String, dynamic>>(
        'crear_cita',
        params: {
          'p_id_negocio': idNegocio,
          'p_id_profesional': idProfesional,
          'p_fecha': fechaStr,
          'p_hora': horaStr,
          'p_servicios': serviciosSeleccionados
              .map((s) => s['id_servicio'])
              .toList(),
        },
      );

      final nuevaCitaResp = Booking(
        businessName: nombreNegocio,
        serviceName: serviciosSeleccionados.map((s) => s['nombre']).join(', '),
        date: fechaStr,
        time: horaStr.substring(0, 5), // Format HH:MM
        status: 'pendiente',
        idCita: cita['id_cita'] as int,
        idNegocio: idNegocio,
        idServicio: serviciosSeleccionados.first['id_servicio'] as int, // Assuming idServicio is required and taking the first one
        idProfesional: idProfesional,
        nombreProfesional: profesionalSeleccionado!['usuarios']['nombreUser'] as String,
        total: (cita['total'] as num).toDouble(),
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
      print('Error guardando cita: $e');
      return null;
    } finally {
      isGuardando = false;
      notifyListeners();
    }
  }

  Future<bool> cancelarCita(int idCita) async {
    try {
      await _supabase
          .from('citas')
          .update({'estado': 'cancelada'})
          .eq('id_cita', idCita);
      await cargarMisCitas();
      return true;
    } catch (e) {
      print('Error cancelando cita: $e');
      return false;
    }
  }

  Future<void> cancelarCitaConMotivo(int idCita, String motivo) async {
    try {
      await _supabase
          .from('citas')
          .update({'estado': 'cancelada', 'motivo_cancelacion': motivo})
          .eq('id_cita', idCita);
      await cargarMisCitas();
    } catch (e) {
      print('Error cancelando con motivo: $e');
    }
  }

  void _limpiarFormulario() {
    serviciosSeleccionados.clear();
    profesionalSeleccionado = null;
    fechaSeleccionada = null;
    horaSeleccionada = null;
    errorFormulario = null;
    profesionalOcupado = false;
    disponibilidadVerificada = false;
  }
}