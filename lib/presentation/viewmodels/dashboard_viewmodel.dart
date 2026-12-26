import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/domain/repositories/i_dashboard_repository.dart';
import 'package:flutter_application_1/domain/usecases/dashboard_entity.dart';
import 'package:flutter_application_1/data/repositories/dashboard_repository.dart';

class DashboardViewModel extends ChangeNotifier {
  final IDashboardRepository _repository;

  DashboardViewModel({IDashboardRepository? repository})
    : _repository = repository ?? DashboardRepository();

  AdminInfoEntity? adminInfo;
  ResumenDiaEntity? resumen;
  List<ProximaCitaEntity> proximasCitas = [];
  List<ServicioPopularEntity> serviciosPopulares = [];
  int? idNegocio;
  bool isLoading = false;

  /// La cuenta es válida, pero no administra ningún negocio.
  bool sinNegocio = false;

  /// No se pudo identificar el negocio: sin él no hay nada que mostrar.
  String? error;

  /// El negocio cargó, pero falló alguna parte del resumen.
  bool resumenIncompleto = false;

  int _peticion = 0;
  bool _disposed = false;

  Future<void> cargarDashboard() async {
    final peticion = ++_peticion;
    bool vigente() => peticion == _peticion && !_disposed;

    isLoading = true;
    error = null;
    sinNegocio = false;
    notifyListeners();

    try {
      final authId = _repository.authIdActual;
      if (authId == null) {
        error = 'Tu sesión terminó. Vuelve a iniciar sesión.';
        return;
      }

      final (info, idUsuario) = await (
        _repository.getAdminInfo(authId),
        _repository.getIdUsuario(authId),
      ).wait;
      final negocio = await _repository.getIdNegocio(idUsuario);
      if (_disposed) return;

      adminInfo = info;
      idNegocio = negocio;
      notifyListeners(); // Las citas pueden empezar a cargar ya.

      // Cada parte falla por separado: un error en una no oculta las demás.
      final completas = await Future.wait([
        _cargarParte(_repository.getResumenDia(negocio), (r) {
          if (vigente()) resumen = r;
        }),
        _cargarParte(_repository.getProximasCitas(negocio), (r) {
          if (vigente()) proximasCitas = r;
        }),
        _cargarParte(_repository.getServiciosPopulares(negocio), (r) {
          if (vigente()) serviciosPopulares = r;
        }),
      ]);
      if (vigente()) resumenIncompleto = completas.contains(false);
    } on SinNegocioException {
      if (vigente()) sinNegocio = true;
    } catch (e) {
      debugPrint('Dashboard: $e');
      if (!vigente()) return;
      if (idNegocio == null) {
        error = 'Revisa tu conexión e inténtalo de nuevo.';
      } else {
        resumenIncompleto = true;
      }
    } finally {
      if (vigente()) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<bool> _cargarParte<T>(
    Future<T> peticion,
    void Function(T) guardar,
  ) async {
    try {
      guardar(await peticion);
      return true;
    } catch (e) {
      debugPrint('Dashboard: $e');
      return false;
    }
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
