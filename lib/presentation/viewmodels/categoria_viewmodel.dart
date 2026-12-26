import 'package:flutter/material.dart';
import 'package:flutter_application_1/domain/usecases/categoria_entity.dart';
import 'package:flutter_application_1/data/repositories/categoria_repository.dart';

class CategoriaViewModel extends ChangeNotifier {
  final CategoriaRepository _repository = CategoriaRepository();

  List<CategoriaEntity> categorias = [];
  CategoriaEntity? selectedCategoria;
  bool isLoading = false;
  String? error;
  bool _disposed = false;

  Future<void> loadCategorias() async {
    if (isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      categorias = await _repository.getCategorias();
    } catch (e) {
      debugPrint('Error al cargar categorías: ${e.runtimeType}');
      error = 'No pudimos cargar las categorías';
    } finally {
      isLoading = false;
      // La pantalla pudo cerrarse mientras llegaba la respuesta.
      if (!_disposed) notifyListeners();
    }
  }

  void selectCategoria(CategoriaEntity categoria) {
    selectedCategoria = categoria;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
