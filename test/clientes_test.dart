import 'dart:async';

import 'package:flutter_application_1/data/models/cliente_model.dart';
import 'package:flutter_application_1/domain/repositories/i_clientes_repository.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/profile/cliente_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

ClienteEntity cliente(
  int id,
  String nombre, {
  int visitas = 0,
  DateTime? primera,
  String telefono = '',
  String? alergias,
}) => ClienteEntity(
  idUsuario: id,
  nombre: nombre,
  telefono: telefono,
  correo: 'c$id@correo.com',
  totalCitas: visitas,
  totalVisitas: visitas,
  primeraVisita: primera,
  totalInvertido: 0,
  serviciosRecibidos: const [],
  alergias: alergias,
);

class RepoFalso implements IClientesRepository {
  List<ClienteEntity> lista = [];
  final detalles = <int, Completer<ClienteEntity>>{};
  Completer<void> guardado = Completer();
  int guardados = 0;
  bool falla = false;

  @override
  Future<List<ClienteEntity>> getClientes(int idNegocio) async =>
      falla ? throw Exception('sin red') : lista;

  @override
  Future<ClienteEntity> getDetalleCliente(int idUsuario, int idNegocio) =>
      (detalles[idUsuario] = Completer()).future;

  @override
  Future<void> guardarPerfilCliente({
    required int idUsuario,
    required int idNegocio,
    String? alergias,
    String? preferencias,
    String? observaciones,
  }) {
    guardados++;
    return guardado.future;
  }
}

void main() {
  final ahora = DateTime(2026, 12, 25);

  group('ClienteModel.fromJson', () {
    test('solo cuentan como visita las citas realizadas', () {
      final c = ClienteModel.fromJson({
        'id_usuario': 1,
        'nombreUser': ' Ana ',
        'foto': 'NULL',
        'citas': [
          {
            'estado': 'completada',
            'fecha_cita': '2026-10-01',
            'total': 500,
            'detalle_cita': [
              {
                'servicios': {'nombre': 'Corte'},
              },
              {'servicios': null},
            ],
          },
          {'estado': 'en_curso', 'fecha_cita': '2026-12-01', 'total': 1000.5},
          {'estado': 'cancelada', 'fecha_cita': '2026-01-01', 'total': 900},
          {'estado': 'pendiente', 'fecha_cita': null, 'total': null},
        ],
        'perfil_cliente_negocio': [
          {'alergias': '', 'preferencias': 'Té', 'observaciones': null},
        ],
      });
      expect(c.nombre, 'Ana');
      expect(c.foto, isNull);
      expect((c.totalCitas, c.totalVisitas), (4, 2));
      expect(c.totalInvertido, 1500.5);
      expect(c.primeraVisita, DateTime(2026, 10));
      expect(c.ultimaVisita, DateTime(2026, 12));
      expect(c.serviciosRecibidos, ['Corte']);
      expect(c.alergias, isNull);
      expect(c.preferencias, 'Té');
    });

    test('acepta la ficha como objeto y tolera campos vacíos', () {
      final c = ClienteModel.fromJson({
        'id_usuario': 1,
        'perfil_cliente_negocio': {'alergias': 'Látex'},
      });
      expect(c.nombre, 'Sin nombre');
      expect(c.alergias, 'Látex');
      expect(c.totalCitas, 0);
    });

    test('con fichas duplicadas usa la más reciente', () {
      final c = ClienteModel.fromJson({
        'id_usuario': 1,
        'perfil_cliente_negocio': [
          {'alergias': null, 'updated_at': '2026-01-01T00:00:00'},
          {'alergias': 'Maní', 'updated_at': '2026-05-01T00:00:00'},
        ],
      });
      expect(c.alergias, 'Maní');
    });
  });

  test('las estadísticas coinciden con las etiquetas', () {
    final e = EstadisticasClientesEntity.desde([
      cliente(1, 'A', visitas: 1, primera: DateTime(2026, 12, 20)),
      cliente(2, 'B', visitas: 7, primera: DateTime(2026)),
      cliente(3, 'C', visitas: 6, primera: DateTime(2026)),
      cliente(4, 'D'),
    ], ahora: ahora);
    expect(
      (e.totalAtendidos, e.clientesNuevos, e.clientesFrecuentes),
      (3, 1, 1),
    );
  });

  test('la búsqueda ignora tildes, mayúsculas y orden', () {
    final c = cliente(1, 'José Muñoz', telefono: '(809) 555-1234');
    for (final q in ['', 'jose', 'JOSÉ', 'munoz jose', 'Jose\u0301', 'C1@']) {
      expect(c.coincideCon(q), isTrue, reason: q);
    }
    expect(c.coincideCon('809 555'), isTrue);
    expect(c.coincideCon('pedro'), isFalse);
    expect(c.coincideCon('829'), isFalse);
  });

  test('los precios llevan separador de miles', () {
    expect(formatoPrecio(0), r'RD$ 0');
    expect(formatoPrecio(1500), r'RD$ 1,500');
    expect(formatoPrecio(1234567.5), r'RD$ 1,234,567.50');
  });

  group('ClientesViewModel', () {
    late RepoFalso repo;
    late ClientesViewModel vm;
    setUp(() {
      repo = RepoFalso()..lista = [cliente(2, 'Zoe'), cliente(1, 'Ángel')];
      vm = ClientesViewModel(repository: repo);
    });

    test('ordena, y conserva búsqueda y datos al recargar', () async {
      expect(await vm.cargarClientes(1), isTrue);
      expect(vm.clientes.map((c) => c.nombre), ['Ángel', 'Zoe']);
      vm.buscarCliente('angel');
      await vm.cargarClientes(1);
      expect(vm.clientesFiltrados.single.nombre, 'Ángel');

      repo.falla = true;
      expect(await vm.cargarClientes(1), isFalse);
      expect(vm.clientes, hasLength(2));
      expect(vm.error, isNot(contains('Exception')));
    });

    test('una respuesta antigua no pisa al cliente nuevo', () async {
      final primera = vm.cargarDetalle(1, 1);
      final segunda = vm.cargarDetalle(2, 1);
      repo.detalles[2]!.complete(cliente(2, 'Zoe'));
      await segunda;
      repo.detalles[1]!.complete(cliente(1, 'Ángel'));
      await primera;
      expect(vm.clienteSeleccionado!.nombre, 'Zoe');

      vm.cargarDetalle(1, 1);
      expect(vm.clienteSeleccionado, isNull);
    });

    Future<bool> guardar() => vm.guardarPerfil(
      1,
      alergias: ' Maní ',
      preferencias: '',
      observaciones: ' ',
    );

    test('guarda una sola vez y actualiza la ficha', () async {
      await vm.cargarClientes(1);
      final carga = vm.cargarDetalle(1, 1);
      repo.detalles[1]!.complete(cliente(1, 'Ángel'));
      await carga;

      final primero = guardar();
      expect(await guardar(), isFalse);
      repo.guardado.complete();
      expect(await primero, isTrue);
      expect(repo.guardados, 1);
      expect(vm.clienteSeleccionado!.alergias, 'Maní');
      expect(vm.clienteSeleccionado!.preferencias, isNull);
      expect(vm.clientes.first.alergias, 'Maní');
    });

    test('avisa si no se pudo guardar y no cambia la ficha', () async {
      final carga = vm.cargarDetalle(1, 1);
      repo.detalles[1]!.complete(cliente(1, 'Ángel', alergias: 'Látex'));
      await carga;
      final resultado = guardar();
      repo.guardado.completeError(Exception('sin red'));
      expect(await resultado, isFalse);
      expect(vm.clienteSeleccionado!.alergias, 'Látex');
      expect(vm.isGuardando, isFalse);
    });

    test('no falla si la pantalla se cierra durante la carga', () async {
      final carga = vm.cargarClientes(1);
      vm.dispose();
      await carga;
    });
  });
}
