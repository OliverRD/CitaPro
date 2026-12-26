import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/admin/admin_comunes.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/admin/tarjeta_cita_admin.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Todas las citas del negocio. Usa el [CitasAdminViewModel] que comparten las
/// pestañas del administrador.
class AdminCitasScreen extends StatelessWidget {
  const AdminCitasScreen({super.key});

  @override
  Widget build(BuildContext context) => NegocioRequerido(
    builder: (context, idNegocio) => _Citas(idNegocio: idNegocio),
  );
}

class _Citas extends StatelessWidget {
  final int idNegocio;
  const _Citas({required this.idNegocio});

  static String _labelFiltro(String filtro) => switch (filtro) {
    'todas' => 'Todas',
    'pendiente' => 'Pendientes',
    'confirmada' => 'Confirmadas',
    'en_curso' => 'En curso',
    'completada' => 'Completadas',
    'rechazada' => 'Rechazadas',
    'cancelada' => 'Canceladas',
    _ => filtro,
  };

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CitasAdminViewModel>();
    Future<void> recargar() => vm.cargarCitas(idNegocio);
    final citas = vm.citas;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Citas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar citas',
            onPressed: recargar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                for (final filtro in CitasAdminViewModel.filtros)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(
                        vm.cargado
                            ? '${_labelFiltro(filtro)} (${vm.contar(filtro)})'
                            : _labelFiltro(filtro),
                      ),
                      selected: vm.filtroActual == filtro,
                      onSelected: (_) => vm.cambiarFiltro(filtro),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: vm.isLoading
                ? const CargandoAdmin(etiqueta: 'Cargando citas')
                : RefreshIndicator(
                    onRefresh: recargar,
                    child: CustomScrollView(
                      // Al cambiar de filtro, la lista empieza desde arriba.
                      key: ValueKey(vm.filtroActual),
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (vm.cargado && vm.aviso != null)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.sm,
                              AppSpacing.md,
                              0,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: AvisoActualizacion(
                                mensaje: vm.aviso!,
                                onRetry: recargar,
                              ),
                            ),
                          ),
                        if (!vm.cargado)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: MessageState.error(
                              title: 'No pudimos cargar las citas',
                              onRetry: recargar,
                            ),
                          )
                        else if (citas.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: vm.filtroActual == 'todas'
                                ? const MessageState(
                                    icon: Icons.event_note_outlined,
                                    title: 'Aún no tienes citas',
                                    message:
                                        'Cuando un cliente reserve, su cita '
                                        'aparecerá aquí.',
                                  )
                                : MessageState(
                                    icon: Icons.filter_list_rounded,
                                    title: 'No hay citas en este estado',
                                    actionLabel: 'Ver todas',
                                    onAction: () => vm.cambiarFiltro('todas'),
                                  ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            sliver: SliverList.builder(
                              itemCount: citas.length,
                              itemBuilder: (_, i) => _CitaConFecha(
                                cita: citas[i],
                                anterior: i == 0 ? null : citas[i - 1],
                                idNegocio: idNegocio,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Una cita, precedida de su fecha si es la primera de ese día.
class _CitaConFecha extends StatelessWidget {
  final CitaAdminEntity cita;
  final CitaAdminEntity? anterior;
  final int idNegocio;

  const _CitaConFecha({
    required this.cita,
    required this.anterior,
    required this.idNegocio,
  });

  @override
  Widget build(BuildContext context) {
    final nuevoDia = anterior == null || !cita.esDelDia(anterior!.fechaCita);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (nuevoDia) ...[
            if (anterior != null) const SizedBox(height: AppSpacing.md),
            SectionTitle(formatFechaRelativa(cita.fechaCita)),
            const SizedBox(height: AppSpacing.sm),
          ],
          TarjetaCitaAdmin(cita: cita, idNegocio: idNegocio),
        ],
      ),
    );
  }
}
