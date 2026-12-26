import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/dashboard_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/admin/admin_comunes.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/admin/tarjeta_cita_admin.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Inicio del administrador: primero lo que hay que atender hoy, después el
/// resto del día y las cifras.
class DashboardScreen extends StatelessWidget {
  /// Abre la pestaña Citas con el filtro indicado.
  final ValueChanged<String>? onVerCitas;

  const DashboardScreen({super.key, this.onVerCitas});

  @override
  Widget build(BuildContext context) => NegocioRequerido(
    builder: (context, idNegocio) =>
        _Inicio(idNegocio: idNegocio, onVerCitas: onVerCitas),
  );
}

class _Inicio extends StatelessWidget {
  final int idNegocio;
  final ValueChanged<String>? onVerCitas;

  const _Inicio({required this.idNegocio, required this.onVerCitas});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DashboardViewModel>();
    final citasVM = context.watch<CitasAdminViewModel>();
    Future<void> recargar() =>
        Future.wait([vm.cargarDashboard(), citasVM.cargarCitas(idNegocio)]);

    final ahora = DateTime.now();
    final acciones = citasVM.requierenAccion(ahora);
    final idsConAccion = {for (final c in acciones) c.idCita};
    final siguientes = vm.proximasCitas
        .where((c) => !idsConAccion.contains(c.idCita))
        .toList();
    final aviso =
        (citasVM.cargado ? citasVM.aviso : null) ??
        (vm.resumenIncompleto
            ? 'Faltan datos del resumen. Revisa tu conexión.'
            : null);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: recargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _Encabezado(info: vm.adminInfo, hoy: ahora),
              const SizedBox(height: AppSpacing.lg),
              if (aviso != null) ...[
                AvisoActualizacion(mensaje: aviso, onRetry: recargar),
                const SizedBox(height: AppSpacing.lg),
              ],

              SectionTitle(
                acciones.isEmpty
                    ? 'Requieren acción'
                    : 'Requieren acción (${acciones.length})',
              ),
              const SizedBox(height: AppSpacing.sm),
              if (citasVM.isLoading)
                const CargandoAdmin(etiqueta: 'Cargando citas')
              else if (!citasVM.cargado)
                AppCard(
                  child: MessageState.error(
                    title: 'No pudimos cargar las citas',
                    onRetry: recargar,
                  ),
                )
              else ...[
                if (acciones.isEmpty) const _TodoAlDia(),
                for (final cita in acciones)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: TarjetaCitaAdmin(
                      cita: cita,
                      idNegocio: idNegocio,
                      conFecha: true,
                    ),
                  ),
                if (onVerCitas != null)
                  _OtrosDias(citasVM: citasVM, hoy: ahora, abrir: onVerCitas!),
              ],

              if (siguientes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const SectionTitle('Más tarde hoy'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final (i, cita) in siguientes.indexed) ...[
                        if (i > 0) const Divider(),
                        _FilaProxima(cita: cita, idNegocio: idNegocio),
                      ],
                    ],
                  ),
                ),
              ],

              if (vm.resumen case final resumen?) ...[
                const SizedBox(height: AppSpacing.lg),
                const SectionTitle('Resumen de hoy'),
                const SizedBox(height: AppSpacing.sm),
                _Resumen(resumen: resumen),
              ],

              if (vm.serviciosPopulares.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                const SectionTitle('Servicios más pedidos'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  child: Column(
                    children: [
                      for (final s in vm.serviciosPopulares)
                        _Cifra(s.nombre, contarCitas(s.totalCitas)),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final AdminInfoEntity? info;
  final DateTime hoy;

  const _Encabezado({required this.info, required this.hoy});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final nombre = info?.nombre.trim() ?? '';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                  style: text.headlineSmall,
                ),
              ),
              Text(
                formatFecha(hoy),
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (!textoMuyGrande(context)) ...[
          const SizedBox(width: AppSpacing.md),
          AvatarPersona(nombre: nombre, foto: info?.foto, radius: 24),
        ],
      ],
    );
  }
}

class _TodoAlDia extends StatelessWidget {
  const _TodoAlDia();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          const Icon(Icons.task_alt_rounded, color: AppColors.success),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estás al día', style: text.titleSmall),
                Text(
                  'Ninguna cita de hoy necesita tu respuesta ahora.',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Accesos a lo que queda por resolver fuera de hoy.
class _OtrosDias extends StatelessWidget {
  final CitasAdminViewModel citasVM;
  final DateTime hoy;
  final ValueChanged<String> abrir;

  const _OtrosDias({
    required this.citasVM,
    required this.hoy,
    required this.abrir,
  });

  @override
  Widget build(BuildContext context) {
    final pendientes = citasVM.pendientesDeOtrosDias(hoy);
    final sinCerrar = citasVM.confirmadasSinCerrar(hoy);
    final text = Theme.of(context).textTheme;

    Widget fila(String texto, String filtro) => ListTile(
      minTileHeight: 48,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      title: Text(
        texto,
        style: text.labelLarge?.copyWith(color: AppColors.primary),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.primary,
      ),
      onTap: () => abrir(filtro),
    );

    return Column(
      children: [
        if (pendientes > 0)
          fila(
            pendientes == 1
                ? '1 solicitud de otro día por responder'
                : '$pendientes solicitudes de otros días por responder',
            'pendiente',
          ),
        if (sinCerrar > 0)
          fila(
            '${contarCitas(sinCerrar)} de días pasados sin cerrar',
            'confirmada',
          ),
      ],
    );
  }
}

class _FilaProxima extends StatelessWidget {
  final ProximaCitaEntity cita;
  final int idNegocio;

  const _FilaProxima({required this.cita, required this.idNegocio});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => abrirDetalleCita(context, cita.idCita, idNegocio),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatHora(cita.hora)} · ${cita.cliente}',
                    style: text.titleSmall,
                  ),
                  Text(
                    cita.servicio,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  final ResumenDiaEntity resumen;
  const _Resumen({required this.resumen});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          _Cifra('Citas de hoy', '${resumen.totalCitas}'),
          _Cifra('Completadas', '${resumen.completadas}'),
          _Cifra('Canceladas o rechazadas', '${resumen.canceladas}'),
          _Cifra('Pagos recibidos', formatPrecio(resumen.ingresosHoy)),
        ],
      ),
    );
  }
}

class _Cifra extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _Cifra(this.etiqueta, this.valor);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.md,
            children: [
              Text(etiqueta, style: text.bodyMedium),
              Text(valor, style: text.titleSmall),
            ],
          ),
        ),
      ),
    );
  }
}
