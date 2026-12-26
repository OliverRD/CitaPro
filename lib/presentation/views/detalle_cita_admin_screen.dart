import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/admin/acciones_cita.dart';
import 'package:flutter_application_1/presentation/widgets/admin/admin_comunes.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Detalle de `CitasAdminViewModel.citaSeleccionada`.
class DetalleCitaAdminScreen extends StatelessWidget {
  final int idNegocio;
  const DetalleCitaAdminScreen({super.key, required this.idNegocio});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CitasAdminViewModel>();
    final cita = vm.citaSeleccionada;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de la cita')),
      body: SafeArea(
        child: cita != null
            ? _Detalle(cita: cita, vm: vm)
            : vm.errorDetalle
            ? Center(
                child: SingleChildScrollView(
                  child: MessageState(
                    icon: Icons.cloud_off_rounded,
                    title: 'No pudimos cargar la cita',
                    message: 'Vuelve atrás e inténtalo de nuevo.',
                    actionLabel: 'Volver',
                    onAction: () => Navigator.pop(context),
                  ),
                ),
              )
            : const CargandoAdmin(etiqueta: 'Cargando la cita'),
      ),
    );
  }
}

class _Detalle extends StatelessWidget {
  final CitaAdminEntity cita;
  final CitasAdminViewModel vm;

  const _Detalle({required this.cita, required this.vm});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ahora = DateTime.now();
    final nota =
        notaDeCita(cita, ahora) ??
        (cita.estado == 'confirmada' && !cita.puedeIniciarseEn(ahora)
            ? 'Podrás iniciarla el día de la cita'
            : null);
    final motivo = cita.motivo?.trim() ?? '';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (vm.errorDetalle) ...[
                AvisoActualizacion(
                  mensaje:
                      'No pudimos actualizar esta cita. Puede haber cambiado.',
                  onRetry: () => vm.cargarDetalle(cita.idCita),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusChip(cita.estado),
              ),
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                header: true,
                child: Text(formatHora(cita.hora), style: text.headlineSmall),
              ),
              Text(formatFechaRelativa(cita.fechaCita), style: text.bodyLarge),
              if (nota != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  nota,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              _Cliente(cita: cita),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Dato(
                      cita.servicios.length > 1 ? 'Servicios' : 'Servicio',
                      cita.servicios.isEmpty
                          ? cita.servicioPrincipal
                          : cita.servicios.join('\n'),
                    ),
                    _Dato('Profesional', cita.nombreProfesional),
                    _Dato(
                      'Duración',
                      '${formatDuracion(cita.duracionMinutos)}, hasta las '
                          '${formatHoraDe(cita.finProgramado)}',
                    ),
                    if (cita.horaInicioReal case final inicio?)
                      _Dato('Empezó', formatHora(inicio)),
                    if (cita.horaFinReal case final fin?)
                      _Dato('Terminó', formatHora(fin)),
                    const Divider(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      children: [
                        Text('Total', style: text.titleSmall),
                        Text(formatPrecio(cita.total), style: text.titleLarge),
                      ],
                    ),
                  ],
                ),
              ),
              if (motivo.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: _Dato(
                    cita.estado == 'rechazada'
                        ? 'Motivo del rechazo'
                        : 'Motivo de la cancelación',
                    motivo,
                    ultimo: true,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (AccionesCita.tiene(cita))
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AccionesCita(cita: cita, vm: vm),
            ),
          ),
      ],
    );
  }
}

class _Cliente extends StatelessWidget {
  final CitaAdminEntity cita;
  const _Cliente({required this.cita});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final telefono = cita.telefonoCliente.trim();
    return AppCard(
      child: Row(
        children: [
          if (!textoMuyGrande(context)) ...[
            AvatarPersona(
              nombre: cita.nombreCliente,
              foto: cita.fotoCliente,
              radius: 24,
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cita.nombreCliente, style: text.titleMedium),
                Text(
                  telefono.isEmpty ? 'Sin teléfono' : telefono,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (telefono.isNotEmpty)
            IconButton(
              tooltip: 'Copiar teléfono',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: telefono));
                if (context.mounted) showAppSnack(context, 'Teléfono copiado');
              },
            ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool ultimo;

  const _Dato(this.etiqueta, this.valor, {this.ultimo = false});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: EdgeInsets.only(bottom: ultimo ? 0 : AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(etiqueta, style: text.bodySmall),
            Text(valor, style: text.bodyLarge),
          ],
        ),
      ),
    );
  }
}
