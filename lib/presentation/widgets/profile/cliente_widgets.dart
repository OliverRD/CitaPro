import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'avatar_usuario.dart';

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// 5 ene 2026
String formatoFecha(DateTime fecha) =>
    '${fecha.day} ${_meses[fecha.month - 1]} ${fecha.year}';

/// RD$ 1,500 (con centavos solo si los hay)
String formatoPrecio(double monto) {
  final partes = monto.toStringAsFixed(2).split('.');
  final miles = partes[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return 'RD\$ $miles${partes[1] == '00' ? '' : '.${partes[1]}'}';
}

/// "Nuevo" o "Frecuente". No ocupa espacio si el cliente no tiene etiqueta.
class EtiquetaCliente extends StatelessWidget {
  final String etiqueta;

  const EtiquetaCliente(this.etiqueta, {super.key});

  @override
  Widget build(BuildContext context) {
    if (etiqueta.isEmpty) return const SizedBox.shrink();
    final (texto, icono, color, fondo) = etiqueta == 'nuevo'
        ? (
            'Nuevo',
            Icons.person_add_alt_rounded,
            AppColors.success,
            AppColors.successSoft,
          )
        : (
            'Frecuente',
            Icons.star_outline_rounded,
            AppColors.primaryDark,
            AppColors.primarySoft,
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              texto,
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class TarjetaCliente extends StatelessWidget {
  final ClienteEntity cliente;
  final VoidCallback onTap;

  const TarjetaCliente({super.key, required this.cliente, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final secundario = text.bodyMedium?.copyWith(
      color: AppColors.textSecondary,
    );
    final ultima = cliente.ultimaVisita;
    final visitas = cliente.totalVisitas;

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarUsuario(nombre: cliente.nombre, foto: cliente.foto),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(cliente.nombre, style: text.titleMedium),
                if (cliente.telefono.isNotEmpty)
                  Text(cliente.telefono, style: secundario),
                Text(
                  ultima == null
                      ? 'Aún sin visitas'
                      : '$visitas ${visitas == 1 ? 'visita' : 'visitas'}, '
                            'última el ${formatoFecha(ultima)}',
                  style: secundario,
                ),
                if (cliente.etiqueta.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  EtiquetaCliente(cliente.etiqueta),
                ],
                if (cliente.alergias != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Alergias: ${cliente.alergias}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Aviso de seguridad: siempre visible, haya o no alergias registradas.
class TarjetaAlergias extends StatelessWidget {
  final String? alergias;

  const TarjetaAlergias(this.alergias, {super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hay = alergias != null;
    return AppCard(
      color: hay ? AppColors.dangerSoft : null,
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              hay ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
              color: hay ? AppColors.danger : AppColors.textSecondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hay ? 'Alergias' : 'Sin alergias registradas',
                    style: text.titleMedium?.copyWith(
                      color: hay ? AppColors.danger : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    alergias ?? 'Pregúntale al cliente antes de atenderlo.',
                    style: hay
                        ? text.bodyLarge
                        : text.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
