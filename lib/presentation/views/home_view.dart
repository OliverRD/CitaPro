import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/client/negocio_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'bookings_view.dart';

class _Negocio {
  final int id;
  final String nombre;
  final String? categoria;
  final String? descripcion;
  final String? imagen;
  final num? precioDesde;

  /// Nombre, categoría y servicios sin tildes ni mayúsculas.
  final String busqueda;

  const _Negocio({
    required this.id,
    required this.nombre,
    this.categoria,
    this.descripcion,
    this.imagen,
    this.precioDesde,
    required this.busqueda,
  });
}

String _normalizar(String texto) {
  const tildes = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};
  return texto.trim().toLowerCase().replaceAllMapped(
    RegExp('[áéíóúü]'),
    (m) => tildes[m[0]]!,
  );
}

String? _texto(Object? valor) =>
    valor is String && valor.trim().isNotEmpty ? valor.trim() : null;

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _supabase = Supabase.instance.client;
  final _searchController = TextEditingController();

  List<_Negocio> _negocios = [];
  List<String> _categorias = [];
  String? _categoria; // null: todas
  bool _isLoading = true;
  bool _error = false;
  int _carga = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Datos que completan la lista: si fallan, los negocios se muestran igual.
  Future<List<Map<String, dynamic>>> _opcional(
    PostgrestFilterBuilder<List<Map<String, dynamic>>> consulta,
  ) async {
    try {
      return await consulta;
    } catch (e) {
      debugPrint('Error cargando datos de los negocios: $e');
      return const [];
    }
  }

  Future<void> _cargar() async {
    final carga = ++_carga;
    setState(() {
      _isLoading = true;
      _error = false;
    });

    try {
      final (negocios, categorias, servicios) = await (
        _supabase.from('negocio').select().then((filas) => filas),
        _opcional(
          _supabase.from('categorias').select('id_categoria, "nombreCateg"'),
        ),
        _opcional(
          _supabase
              .from('servicios')
              .select('id_negocio, nombre, precio')
              .eq('activo', true),
        ),
      ).wait;
      if (!mounted || carga != _carga) return;

      final nombreCategoria = {
        for (final c in categorias) c['id_categoria']: _texto(c['nombreCateg']),
      };
      final serviciosDe = <Object?, List<Map<String, dynamic>>>{};
      for (final s in servicios) {
        serviciosDe.putIfAbsent(s['id_negocio'], () => []).add(s);
      }

      _negocios = [
        for (final n in negocios)
          _crearNegocio(
            n,
            _texto(n['categoria']) ?? nombreCategoria[n['id_categoria']],
            serviciosDe[n['id_negocio']] ?? const [],
          ),
      ];
      // Solo las categorías que tienen negocios, para que ningún filtro
      // conocido quede vacío.
      _categorias =
          {
            for (final n in _negocios)
              if (n.categoria != null) _normalizar(n.categoria!): n.categoria!,
          }.values.toList()..sort(
            (a, b) => _normalizar(a).compareTo(_normalizar(b)),
          );
      if (!_categorias.contains(_categoria)) _categoria = null;
    } catch (e) {
      if (!mounted || carga != _carga) return;
      _error = true;
      debugPrint('Error cargando negocios: $e');
    }
    setState(() => _isLoading = false);
  }

  static _Negocio _crearNegocio(
    Map<String, dynamic> fila,
    String? categoria,
    List<Map<String, dynamic>> servicios,
  ) {
    final nombre = _texto(fila['nombre']) ?? 'Negocio';
    final precios = [for (final s in servicios) ?s['precio'] as num?]..sort();
    return _Negocio(
      id: fila['id_negocio'] as int,
      nombre: nombre,
      categoria: categoria,
      descripcion: _texto(fila['descripcion']),
      imagen: _texto(fila['imagen']),
      precioDesde: precios.firstOrNull,
      busqueda: _normalizar(
        [
          nombre,
          ?categoria,
          for (final s in servicios) ?_texto(s['nombre']),
        ].join(' '),
      ),
    );
  }

  List<_Negocio> get _visibles {
    final palabras = _normalizar(_searchController.text).split(RegExp(r'\s+'));
    final categoria = _categoria == null ? null : _normalizar(_categoria!);
    return _negocios
        .where(
          (n) =>
              (categoria == null ||
                  _normalizar(n.categoria ?? '') == categoria) &&
              palabras.every(n.busqueda.contains),
        )
        .toList();
  }

  void _limpiarFiltros() => setState(() {
    _searchController.clear();
    _categoria = null;
  });

  void _reservar(_Negocio negocio) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BookingsView(idNegocio: negocio.id, nombreNegocio: negocio.nombre),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _visibles;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('CitaPro'),
      ),
      body: _isLoading && _negocios.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Cargando negocios',
              ),
            )
          : RefreshIndicator(
              onRefresh: _cargar,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (_error)
                    SliverToBoxAdapter(
                      child: MessageState.error(
                        title: 'No pudimos cargar los negocios',
                        onRetry: _cargar,
                      ),
                    )
                  else if (_negocios.isEmpty)
                    const SliverToBoxAdapter(
                      child: MessageState(
                        icon: Icons.storefront_outlined,
                        title: 'Aún no hay negocios',
                        message: 'Vuelve pronto para reservar tu cita.',
                      ),
                    ),
                  if (_negocios.isNotEmpty) ...[
                    SliverToBoxAdapter(child: _filtros()),
                    if (visibles.isEmpty)
                      SliverToBoxAdapter(
                        child: MessageState(
                          icon: Icons.search_off_rounded,
                          title: 'No encontramos negocios',
                          message: 'Prueba con otra búsqueda o categoría.',
                          actionLabel: 'Quitar filtros',
                          onAction: _limpiarFiltros,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        sliver: SliverList.separated(
                          itemCount: visibles.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (_, i) {
                            final n = visibles[i];
                            return NegocioCard(
                              nombre: n.nombre,
                              categoria: n.categoria,
                              descripcion: n.descripcion,
                              imagen: n.imagen,
                              precioDesde: n.precioDesde,
                              onTap: () => _reservar(n),
                            );
                          },
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _filtros() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  '¿Qué quieres reservar?',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: 'Buscar negocio o servicio',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(_searchController.clear),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (_categorias.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                for (final c in [null, ..._categorias])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(c ?? 'Todos'),
                      selected: _categoria == c,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: (_) => setState(() => _categoria = c),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
