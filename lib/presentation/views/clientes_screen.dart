import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:flutter_application_1/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/profile/cliente_widgets.dart';
import 'detalle_cliente_screen.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _viewModel = ClientesViewModel();
  final _searchController = TextEditingController();
  int? _idNegocio;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // El menú crea esta pantalla antes de que el panel sepa el id del negocio.
    final id = Provider.of<DashboardViewModel>(context).idNegocio;
    if (id == null || id == _idNegocio) return;
    _idNegocio = id;
    scheduleMicrotask(() {
      if (mounted) _viewModel.cargarClientes(id);
    });
  }

  Future<void> _recargar() async {
    final id = _idNegocio;
    if (id == null) {
      await context.read<DashboardViewModel>().cargarDashboard();
      return;
    }
    final correcto = await _viewModel.cargarClientes(id);
    if (!correcto && mounted && _viewModel.clientes.isNotEmpty) {
      showAppSnack(
        context,
        'No pudimos actualizar la lista. Inténtalo de nuevo.',
        error: true,
      );
    }
  }

  void _abrir(ClienteEntity cliente) {
    final id = _idNegocio;
    if (id == null) return;
    _viewModel.cargarDetalle(cliente.idUsuario, id);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: _viewModel,
          child: DetalleClienteScreen(idNegocio: id),
        ),
      ),
    );
  }

  void _verTodos() {
    _searchController.clear();
    _viewModel
      ..buscarCliente('')
      ..filtrarPor(FiltroClientes.todos);
  }

  @override
  void dispose() {
    _viewModel.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panel = context.watch<DashboardViewModel>();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Clientes'),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _recargar,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: _contenido(_viewModel, panel),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _contenido(ClientesViewModel vm, DashboardViewModel panel) {
    if (vm.clientes.isEmpty) {
      final fallo =
          vm.error != null ||
          (panel.idNegocio == null && !panel.isLoading && panel.error != null);
      final cargado = vm.estadisticas != null && !vm.isLoading;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: fallo
              ? MessageState.error(
                  title: 'No pudimos cargar los clientes',
                  onRetry: _recargar,
                )
              : panel.sinNegocio
              ? MessageState(
                  icon: Icons.storefront_outlined,
                  title: 'Tu cuenta no tiene un negocio',
                  message: 'Cuando lo tenga, verás aquí a tus clientes.',
                  actionLabel: 'Actualizar',
                  onAction: _recargar,
                )
              : cargado
              ? const MessageState(
                  icon: Icons.people_outline_rounded,
                  title: 'Aún no tienes clientes',
                  message: 'Aparecerán aquí cuando reserven su primera cita.',
                )
              : const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Cargando clientes',
                  ),
                ),
        ),
      ];
    }

    final resultados = vm.clientesFiltrados;
    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        sliver: SliverToBoxAdapter(child: _buscadorYFiltros(vm)),
      ),
      if (resultados.isEmpty)
        SliverFillRemaining(
          hasScrollBody: false,
          child: MessageState(
            icon: Icons.search_off_rounded,
            title: 'Ningún cliente coincide',
            message: 'Prueba con otro nombre, teléfono o correo.',
            actionLabel: 'Ver todos',
            onAction: _verTodos,
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          sliver: SliverList.separated(
            itemCount: resultados.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (_, i) => TarjetaCliente(
              key: ValueKey(resultados[i].idUsuario),
              cliente: resultados[i],
              onTap: () => _abrir(resultados[i]),
            ),
          ),
        ),
    ];
  }

  Widget _buscadorYFiltros(ClientesViewModel vm) {
    final datos = vm.estadisticas;
    Widget chip(FiltroClientes filtro, String nombre, int total) => ChoiceChip(
      label: Text('$nombre ($total)'),
      selected: vm.filtro == filtro,
      onSelected: (_) => vm.filtrarPor(filtro),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: vm.buscarCliente,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Buscar cliente',
            hintText: 'Nombre, teléfono o correo',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: vm.busqueda.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Borrar búsqueda',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchController.clear();
                      vm.buscarCliente('');
                    },
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            chip(FiltroClientes.todos, 'Todos', vm.clientes.length),
            chip(FiltroClientes.nuevos, 'Nuevos', datos?.clientesNuevos ?? 0),
            chip(
              FiltroClientes.frecuentes,
              'Frecuentes',
              datos?.clientesFrecuentes ?? 0,
            ),
          ],
        ),
        Text(
          'Atendidos: ${datos?.totalAtendidos ?? 0} de ${vm.clientes.length}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
