import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/data/models/booking_model.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'formato.dart';

/// Resumen de una cita del cliente: cuándo, dónde, qué y cuánto.
class CitaCard extends StatelessWidget {
  final Booking cita;

  /// Acción de la cita, junto al precio.
  final Widget? accion;

  const CitaCard({super.key, required this.cita, this.accion});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final motivo = cita.motivo;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En dos líneas si la fecha y el estado no caben juntos.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  formatoFechaHora(cita.date, cita.time),
                  style: text.titleMedium,
                ),
                StatusChip(cita.status),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(cita.businessName, style: text.titleSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(cita.serviceName, style: text.bodyMedium),
          Text(
            'Con ${cita.nombreProfesional}',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          if (motivo != null &&
              const {'cancelada', 'rechazada'}.contains(cita.status)) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Motivo: $motivo', style: text.bodySmall),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: accion == null ? 0 : 48,
              minWidth: double.infinity,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(formatoPrecio(cita.total), style: text.titleMedium),
                ?accion,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
