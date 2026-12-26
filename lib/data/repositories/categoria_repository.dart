import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_application_1/domain/repositories/i_categoria_repository.dart';
import 'package:flutter_application_1/domain/usecases/categoria_entity.dart';
import 'package:flutter_application_1/data/models/categoria_model.dart';

class CategoriaRepository implements ICategoriaRepository {
  final _supabase = Supabase.instance.client;

  @override
  Future<List<CategoriaEntity>> getCategorias() async {
    final filas = await _supabase
        .from('categorias')
        .select('id_categoria, "nombreCateg", "descripcionCateg"')
        .order('id_categoria', ascending: true);

    return [
      for (final fila in filas)
        CategoriaModel.fromJson({
          ...fila,
          // Una descripción vacía no debe impedir cargar toda la lista.
          'descripcionCateg': fila['descripcionCateg'] ?? '',
        }),
    ];
  }
}
