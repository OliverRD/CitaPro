import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/views/detalle_cita_admin_screen.dart';
import 'package:flutter_application_1/presentation/widgets/admin/acciones_cita.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Abre el detalle al momento; los datos se actualizan ya en la pantalla.
void abrirDetalleCita(BuildContext context, int idCita, int idNegocio) {
  final vm = context.read<CitasAdminViewModel>()..cargarDetalle(idCita);
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: vm,
        child: DetalleCitaAdminScreen(idNegocio: idNegocio),
      ),
    ),
  );
}

/// Cita con lo que hace falta para decidir: cuándo, quién, qué y el siguiente
/// paso. Al pulsarla se abre el detalle.
class TarjetaCitaAdmin extends StatelessWidget {
  final CitaAdminEntity cita;
  final int idNegocio;

  /// Muestra la fecha junto a la hora si la cita no es de hoy.
  final bool conFecha;

  const TarjetaCitaAdmin({
    super.key,
    required this.cita,
    required this.idNegocio,
    this.conFecha = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ahora = DateTime.now();
    final nota = notaDeCita(cita, ahora);
    final servicios = cita.servicios.isEmpty
        ? cita.servicioPrincipal
        : cita.servicios.join(', ');

    return AppCard(
      onTap: () => abrirDetalleCita(context, cita.idCita, idNegocio),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text.rich(
                TextSpan(
                  text: formatHora(cita.hora),
                  style: text.titleMedium,
                  children: [
                    TextSpan(
                      text: '  ${formatDuracion(cita.duracionMinutos)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusChip(cita.estado),
            ],
          ),
          if (conFecha && !cita.esDelDia(ahora))
            Text(formatFechaRelativa(cita.fechaCita), style: text.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          Text(cita.nombreCliente, style: text.titleSmall),
          Text(
            '$servicios con ${cita.nombreProfesional}',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          if (nota != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              nota,
              style: text.labelMedium?.copyWith(
                color: cita.estado == 'en_curso'
                    ? AppColors.accent
                    : AppColors.warning,
              ),
            ),
          ],
          if (AccionesCita.tiene(cita)) ...[
            const SizedBox(height: AppSpacing.md),
            AccionesCita(cita: cita, vm: context.watch<CitasAdminViewModel>()),
          ],
        ],
      ),
    );
  }
}
