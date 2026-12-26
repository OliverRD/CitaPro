import 'package:flutter_application_1/domain/usecases/dashboard_entity.dart';

abstract class IDashboardRepository {
  /// Id de autenticación de la sesión actual, o null si no hay sesión.
  String? get authIdActual;
  Future<AdminInfoEntity> getAdminInfo(String authId);
  Future<int> getIdUsuario(String authId);

  /// Lanza [SinNegocioException] si el usuario no administra ningún negocio.
  Future<int> getIdNegocio(int idUsuario);
  Future<ResumenDiaEntity> getResumenDia(int idNegocio);
  Future<List<ProximaCitaEntity>> getProximasCitas(int idNegocio);
  Future<List<ServicioPopularEntity>> getServiciosPopulares(int idNegocio);
}
