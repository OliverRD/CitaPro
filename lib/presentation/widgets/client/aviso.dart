import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';

enum TipoAviso { info, exito, error }

/// Mensaje dentro de la pantalla, con icono. Los lectores de pantalla lo
/// anuncian cuando aparece.
class Aviso extends StatelessWidget {
  final String mensaje;
  final TipoAviso tipo;
  final String? accion;
  final VoidCallback? onAccion;

  const Aviso(
    this.mensaje, {
    super.key,
    this.tipo = TipoAviso.info,
    this.accion,
    this.onAccion,
  });

  @override
  Widget build(BuildContext context) {
    final (color, fondo, icono) = switch (tipo) {
      TipoAviso.info => (
        AppColors.primaryDark,
        AppColors.primarySoft,
        Icons.info_outline_rounded,
      ),
      TipoAviso.exito => (
        AppColors.success,
        AppColors.successSoft,
        Icons.check_circle_outline_rounded,
      ),
      TipoAviso.error => (
        AppColors.danger,
        AppColors.dangerSoft,
        Icons.error_outline_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icono, size: 20, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mensaje,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: color),
                  ),
                  if (accion != null && onAccion != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(onPressed: onAccion, child: Text(accion!)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
