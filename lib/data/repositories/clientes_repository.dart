import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_application_1/domain/repositories/i_clientes_repository.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';
import 'package:flutter_application_1/data/models/cliente_model.dart';

class ClientesRepository implements IClientesRepository {
  final _supabase = Supabase.instance.client;

  // !inner: solo usuarios con alguna cita en el negocio filtrado.
  static const _select = '''
    id_usuario, "nombreUser", "telefonoUser", "correoUser", foto,
    citas!citas_id_cliente_fkey!inner(
      fecha_cita, total, estado,
      detalle_cita(
        servicios(nombre)
      )
    ),
    perfil_cliente_negocio(alergias, preferencias, observaciones, updated_at)
  ''';

  @override
  Future<List<ClienteEntity>> getClientes(int idNegocio) async {
    final res = await _supabase
        .from('usuarios')
        .select(_select)
        .eq('citas.id_negocio', idNegocio)
        .eq('perfil_cliente_negocio.id_negocio', idNegocio);

    return res.map(ClienteModel.fromJson).toList();
  }

  @override
  Future<ClienteEntity> getDetalleCliente(int idUsuario, int idNegocio) async {
    final res = await _supabase
        .from('usuarios')
        .select(_select)
        .eq('id_usuario', idUsuario)
        .eq('citas.id_negocio', idNegocio)
        .eq('perfil_cliente_negocio.id_negocio', idNegocio)
        .single();

    return ClienteModel.fromJson(res);
  }

  @override
  Future<void> guardarPerfilCliente({
    required int idUsuario,
    required int idNegocio,
    String? alergias,
    String? preferencias,
    String? observaciones,
  }) async {
    final notas = {
      'alergias': alergias,
      'preferencias': preferencias,
      'observaciones': observaciones,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    // Un upsert sin onConflict solo detecta la clave primaria: si esta no es
    // (id_usuario, id_negocio), duplicaría la ficha en cada guardado.
    final actualizadas = await _supabase
        .from('perfil_cliente_negocio')
        .update(notas)
        .eq('id_usuario', idUsuario)
        .eq('id_negocio', idNegocio)
        .select('id_usuario');
    if (actualizadas.isNotEmpty) return;

    await _supabase.from('perfil_cliente_negocio').insert({
      'id_usuario': idUsuario,
      'id_negocio': idNegocio,
      ...notas,
    });
  }
}
