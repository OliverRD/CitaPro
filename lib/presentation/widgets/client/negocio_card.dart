import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'formato.dart';

/// Negocio de la lista de inicio. Toda la tarjeta abre la reserva.
class NegocioCard extends StatelessWidget {
  final String nombre;
  final String? categoria;
  final String? descripcion;
  final String? imagen;
  final num? precioDesde;
  final VoidCallback onTap;

  const NegocioCard({
    super.key,
    required this.nombre,
    this.categoria,
    this.descripcion,
    this.imagen,
    this.precioDesde,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodyMedium?.copyWith(
      color: AppColors.textSecondary,
    );
    return Semantics(
      button: true,
      hint: 'Reservar',
      child: AppCard(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Foto(imagen),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: text.titleMedium),
                  if (categoria != null) Text(categoria!, style: secundario),
                  if (descripcion != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      descripcion!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: secundario,
                    ),
                  ],
                  if (precioDesde != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Desde ${formatoPrecio(precioDesde!)}',
                      style: text.titleSmall,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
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

class _Foto extends StatelessWidget {
  static const _lado = 64.0;
  static const _vacia = SizedBox.square(
    dimension: _lado,
    child: ColoredBox(
      color: AppColors.primarySoft,
      child: Icon(Icons.storefront_rounded, color: AppColors.primaryDark),
    ),
  );

  final String? url;

  const _Foto(this.url);

  @override
  Widget build(BuildContext context) {
    // Algunas imágenes son rutas del teléfono de quien registró el negocio.
    final esWeb = url != null && url!.startsWith(RegExp('https?://'));
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: esWeb
            ? Image.network(
                url!,
                width: _lado,
                height: _lado,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _vacia,
              )
            : _vacia,
      ),
    );
  }
}
