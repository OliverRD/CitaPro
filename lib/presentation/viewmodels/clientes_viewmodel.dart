import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/data/repositories/clientes_repository.dart';
import 'package:flutter_application_1/domain/repositories/i_clientes_repository.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';

enum FiltroClientes { todos, nuevos, frecuentes }

class ClientesViewModel extends ChangeNotifier {
  final IClientesRepository _repository;

  ClientesViewModel({IClientesRepository? repository})
    : _repository = repository ?? ClientesRepository();

  List<ClienteEntity> clientes = [];
  List<ClienteEntity> clientesFiltrados = [];
  EstadisticasClientesEntity? estadisticas;
  ClienteEntity? clienteSeleccionado;
  bool isLoading = false;
  bool isLoadingDetalle = false;
  bool isGuardando = false;
  String? error;
  String? errorDetalle;

  String _busqueda = '';
  FiltroClientes _filtro = FiltroClientes.todos;
  String get busqueda => _busqueda;
  FiltroClientes get filtro => _filtro;

  // Cada carga lleva un número; solo se acepta la respuesta de la última.
  int _cargaLista = 0;
  int _cargaDetalle = 0;
  int? _idDetalle;
  bool _disposed = false;

  /// Devuelve false si falló. Los datos ya cargados se conservan.
  Future<bool> cargarClientes(int idNegocio) async {
    final carga = ++_cargaLista;
    isLoading = true;
    error = null;
    _notificar();

    try {
      final lista = await _repository.getClientes(idNegocio);
      if (carga != _cargaLista) return true;
      final claves = {
        for (final c in lista) c.idUsuario: normalizarTexto(c.nombre),
      };
      clientes = [...lista]
        ..sort((a, b) => claves[a.idUsuario]!.compareTo(claves[b.idUsuario]!));
      _actualizarDerivados();
    } catch (e) {
      debugPrint('Error cargando clientes: $e');
      if (carga != _cargaLista) return true;
      error = 'No pudimos cargar los clientes';
    }
    isLoading = false;
    _notificar();
    return error == null;
  }

  Future<void> cargarDetalle(int idUsuario, int idNegocio) async {
    final carga = ++_cargaDetalle;
    _idDetalle = idUsuario;
    if (clienteSeleccionado?.idUsuario != idUsuario) clienteSeleccionado = null;
    isLoadingDetalle = true;
    errorDetalle = null;
    _notificar();

    try {
      final cliente = await _repository.getDetalleCliente(idUsuario, idNegocio);
      if (carga != _cargaDetalle) return;
      _reemplazar(cliente);
    } catch (e) {
      debugPrint('Error cargando el detalle del cliente: $e');
      if (carga != _cargaDetalle) return;
      errorDetalle = 'No pudimos cargar los datos del cliente';
    }
    isLoadingDetalle = false;
    _notificar();
  }

  Future<void> recargarDetalle(int idNegocio) async {
    final id = _idDetalle;
    if (id != null) await cargarDetalle(id, idNegocio);
  }

  /// Devuelve true si se guardó. Ignora las llamadas repetidas mientras guarda.
  Future<bool> guardarPerfil(
    int idNegocio, {
    required String alergias,
    required String preferencias,
    required String observaciones,
  }) async {
    final cliente = clienteSeleccionado;
    if (cliente == null || isGuardando) return false;

    String? limpiar(String s) => s.trim().isEmpty ? null : s.trim();
    final actualizado = cliente.conNotas(
      alergias: limpiar(alergias),
      preferencias: limpiar(preferencias),
      observaciones: limpiar(observaciones),
    );

    isGuardando = true;
    _notificar();
    try {
      await _repository.guardarPerfilCliente(
        idUsuario: actualizado.idUsuario,
        idNegocio: idNegocio,
        alergias: actualizado.alergias,
        preferencias: actualizado.preferencias,
        observaciones: actualizado.observaciones,
      );
      if (_idDetalle == actualizado.idUsuario) {
        // Una recarga pedida antes de guardar traería las notas viejas.
        _cargaDetalle++;
        isLoadingDetalle = false;
      }
      _reemplazar(actualizado);
      return true;
    } catch (e) {
      debugPrint('Error guardando la ficha del cliente: $e');
      return false;
    } finally {
      isGuardando = false;
      _notificar();
    }
  }

  void buscarCliente(String query) {
    _busqueda = query;
    _actualizarDerivados();
    _notificar();
  }

  void filtrarPor(FiltroClientes filtro) {
    _filtro = filtro;
    _actualizarDerivados();
    _notificar();
  }

  void _reemplazar(ClienteEntity cliente) {
    if (_idDetalle == cliente.idUsuario) clienteSeleccionado = cliente;
    clientes = [
      for (final c in clientes) c.idUsuario == cliente.idUsuario ? cliente : c,
    ];
    _actualizarDerivados();
  }

  void _actualizarDerivados() {
    estadisticas = EstadisticasClientesEntity.desde(clientes);
    clientesFiltrados = clientes
        .where(
          (c) => switch (_filtro) {
            FiltroClientes.todos => true,
            FiltroClientes.nuevos => c.etiqueta == 'nuevo',
            FiltroClientes.frecuentes => c.etiqueta == 'frecuente',
          },
        )
        .where((c) => c.coincideCon(_busqueda))
        .toList();
  }

  void _notificar() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
