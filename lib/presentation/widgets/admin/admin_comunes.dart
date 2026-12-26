import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Foto de una persona, o su inicial si no hay foto o no carga.
class AvatarPersona extends StatelessWidget {
  final String nombre;
  final String? foto;
  final double radius;

  const AvatarPersona({
    super.key,
    required this.nombre,
    this.foto,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final limpio = nombre.trim();
    final url = foto;
    final tieneFoto = url != null && url.startsWith('http');
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primarySoft,
        foregroundImage: tieneFoto ? NetworkImage(url) : null,
        onForegroundImageError: tieneFoto ? (_, _) {} : null,
        child: Text(
          limpio.isEmpty ? '?' : limpio.characters.first.toUpperCase(),
          textScaler: TextScaler.noScaling,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppColors.primaryDark),
        ),
      ),
    );
  }
}

/// Con texto muy grande se oculta lo decorativo para dejar sitio a las palabras.
bool textoMuyGrande(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) > 1.5;

class CargandoAdmin extends StatelessWidget {
  final String etiqueta;

  const CargandoAdmin({super.key, this.etiqueta = 'Cargando'});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: CircularProgressIndicator(semanticsLabel: etiqueta),
    ),
  );
}

/// Fallo que no impide ver los datos que ya estaban en pantalla.
class AvisoActualizacion extends StatelessWidget {
  final String mensaje;
  final VoidCallback onRetry;

  const AvisoActualizacion({
    super.key,
    required this.mensaje,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: AppCard(
        color: AppColors.warningSoft,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 20,
                  color: AppColors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    mensaje,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}

/// Muestra [builder] cuando ya se conoce el negocio del administrador; antes,
/// la carga o el motivo por el que no se pudo obtener.
class NegocioRequerido extends StatelessWidget {
  final Widget Function(BuildContext context, int idNegocio) builder;

  const NegocioRequerido({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final (idNegocio, sinNegocio, error) = context.select(
      (DashboardViewModel vm) => (vm.idNegocio, vm.sinNegocio, vm.error),
    );
    if (idNegocio != null) return builder(context, idNegocio);

    final recargar = context.read<DashboardViewModel>().cargarDashboard;
    return Scaffold(
      body: SafeArea(
        child: !sinNegocio && error == null
            ? const CargandoAdmin(etiqueta: 'Cargando tu negocio')
            : Center(
                child: SingleChildScrollView(
                  child: sinNegocio
                      ? MessageState(
                          icon: Icons.storefront_outlined,
                          title: 'Tu cuenta no tiene un negocio',
                          message:
                              'Cuando tu negocio esté registrado, verás aquí '
                              'sus citas.',
                          actionLabel: 'Volver a comprobar',
                          onAction: recargar,
                        )
                      : MessageState.error(
                          title: 'No pudimos cargar tu negocio',
                          message: error,
                          onRetry: recargar,
                        ),
                ),
              ),
      ),
    );
  }
}
