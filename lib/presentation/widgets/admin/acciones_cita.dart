import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cita_admin_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/admin/rechazar_cita_sheet.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Botones con el siguiente paso posible de una cita, según su estado. No ocupa
/// espacio si no hay nada que hacer.
class AccionesCita extends StatelessWidget {
  final CitaAdminEntity cita;
  final CitasAdminViewModel vm;

  const AccionesCita({super.key, required this.cita, required this.vm});

  static bool tiene(CitaAdminEntity cita) =>
      cita.estado == 'pendiente' ||
      cita.estado == 'en_curso' ||
      cita.puedeIniciarseEn(DateTime.now());

  @override
  Widget build(BuildContext context) {
    if (!tiene(cita)) return const SizedBox.shrink();
    final ocupada = vm.enAccion(cita.idCita);

    return switch (cita.estado) {
      'pendiente' => _Pareja(
        principal: PrimaryButton(
          label: 'Confirmar',
          loading: ocupada,
          onPressed: () => _ejecutar(
            context,
            () => vm.confirmarCita(cita.idCita),
            'Cita de ${cita.nombreCliente} confirmada',
          ),
        ),
        secundario: OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: ocupada ? null : () => _rechazar(context),
          child: const Text('Rechazar'),
        ),
      ),
      'confirmada' => PrimaryButton(
        label: 'Iniciar cita',
        icon: Icons.play_arrow_rounded,
        loading: ocupada,
        onPressed: () => _ejecutar(
          context,
          () => vm.iniciarCita(cita.idCita),
          'Cita de ${cita.nombreCliente} iniciada',
        ),
      ),
      _ => PrimaryButton(
        label: 'Finalizar cita',
        icon: Icons.check_rounded,
        loading: ocupada,
        onPressed: () => _finalizar(context),
      ),
    };
  }

  Future<void> _rechazar(BuildContext context) async {
    final ancla = Navigator.of(context).context;
    final motivo = await pedirMotivoRechazo(context, cita.nombreCliente);
    if (motivo == null || !ancla.mounted) return;
    await _ejecutar(
      ancla,
      () => vm.rechazarCita(cita.idCita, motivo),
      'Cita de ${cita.nombreCliente} rechazada',
    );
  }

  Future<void> _finalizar(BuildContext context) async {
    final ancla = Navigator.of(context).context;
    final seguro = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text('¿Finalizar la cita de ${cita.nombreCliente}?'),
        content: const Text(
          'Quedará como completada y no podrás volver a abrirla.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Seguir en curso'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Finalizar cita'),
          ),
        ],
      ),
    );
    if (seguro != true || !ancla.mounted) return;
    await _ejecutar(
      ancla,
      () => vm.finalizarCita(cita.idCita),
      'Cita de ${cita.nombreCliente} completada',
    );
  }

  Future<void> _ejecutar(
    BuildContext context,
    Future<ResultadoAccion> Function() accion,
    String mensajeOk,
  ) async {
    // La tarjeta puede desaparecer de la lista al terminar la acción; el aviso
    // se ancla al navegador para que siempre se vea.
    final ancla = context is StatefulElement && context.state is NavigatorState
        ? context
        : Navigator.of(context).context;
    final resultado = await accion();
    if (!ancla.mounted) return;
    switch (resultado) {
      case ResultadoAccion.ok:
        showAppSnack(ancla, mensajeOk);
      case ResultadoAccion.cambiada:
        showAppSnack(ancla, 'Esta cita ya cambió; actualizamos la lista');
      case ResultadoAccion.error:
        showAppSnack(
          ancla,
          'No pudimos guardar el cambio. Inténtalo de nuevo.',
          error: true,
        );
      case ResultadoAccion.ocupada:
        break;
    }
  }
}

/// Dos botones en fila, o apilados si no caben (pantalla estrecha o texto
/// grande). El principal va a la derecha o arriba.
class _Pareja extends StatelessWidget {
  final Widget principal;
  final Widget secundario;

  const _Pareja({required this.principal, required this.secundario});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, medidas) {
        final minimo = MediaQuery.textScalerOf(context).scale(240);
        if (medidas.maxWidth < minimo) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              principal,
              const SizedBox(height: AppSpacing.sm),
              secundario,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: secundario),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: principal),
          ],
        );
      },
    );
  }
}

/// Por qué una cita confirmada o en curso está como está, si hace falta decirlo.
String? notaDeCita(CitaAdminEntity cita, DateTime ahora) {
  if (cita.estado == 'en_curso') {
    final fin = cita.finEsperado;
    return fin == null || ahora.isAfter(fin)
        ? null
        : 'Termina a las ${formatHoraDe(fin)}';
  }
  if (cita.estado == 'pendiente' && ahora.isAfter(cita.inicioProgramado)) {
    return 'La hora ya pasó y no se respondió';
  }
  if (cita.estado == 'confirmada' && ahora.isAfter(cita.inicioProgramado)) {
    return 'La hora ya pasó y no se ha iniciado';
  }
  return null;
}
