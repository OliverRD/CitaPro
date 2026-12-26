import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/calendario_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/calendario_viewmodel.dart';
import 'package:flutter_application_1/presentation/viewmodels/citas_admin_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/admin/admin_comunes.dart';
import 'package:flutter_application_1/presentation/widgets/admin/formato_admin.dart';
import 'package:flutter_application_1/presentation/widgets/admin/tarjeta_cita_admin.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Agenda del negocio por día. Muestra todas las citas, sea cual sea su hora.
class CalendarioScreen extends StatelessWidget {
  const CalendarioScreen({super.key});

  @override
  Widget build(BuildContext context) => NegocioRequerido(
    builder: (context, idNegocio) => _Agenda(idNegocio: idNegocio),
  );
}

class _Agenda extends StatefulWidget {
  final int idNegocio;
  const _Agenda({required this.idNegocio});

  @override
  State<_Agenda> createState() => _AgendaState();
}

class _AgendaState extends State<_Agenda> {
  @override
  void initState() {
    super.initState();
    // Tras el primer frame: cargar avisa a los widgets que se están creando.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<CalendarioViewModel>().cargarCitas(widget.idNegocio);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CalendarioViewModel>();
    Future<void> recargar() => vm.cargarCitas(widget.idNegocio);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          TextButton(
            onPressed: () => vm.cambiarFecha(DateTime.now(), widget.idNegocio),
            child: const Text('Hoy'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: recargar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          children: [
            _SelectorFecha(vm: vm, idNegocio: widget.idNegocio),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(
                    vm.cargado && vm.citas.isNotEmpty
                        ? '${formatFechaRelativa(vm.fechaSeleccionada)} '
                              '(${contarCitas(vm.citas.length)})'
                        : formatFechaRelativa(vm.fechaSeleccionada),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (vm.isLoading)
                    const CargandoAdmin(etiqueta: 'Cargando citas del día')
                  else if (!vm.cargado)
                    MessageState.error(
                      title: 'No pudimos cargar este día',
                      onRetry: recargar,
                    )
                  else ...[
                    if (vm.error != null) ...[
                      AvisoActualizacion(mensaje: vm.error!, onRetry: recargar),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    if (vm.citas.isEmpty)
                      const MessageState(
                        icon: Icons.event_available_outlined,
                        title: 'No hay citas este día',
                        message:
                            'Elige otro día para ver su agenda. Las '
                            'canceladas y rechazadas están en Citas.',
                      ),
                    ..._citasYHuecos(vm.citas),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Las citas por hora, señalando los huecos de una hora o más entre ellas.
  List<Widget> _citasYHuecos(List<CalendarioCitaEntity> citas) {
    final widgets = <Widget>[];
    // Fin más tardío hasta ahora: con varios profesionales se solapan citas.
    int? ocupadoHasta;
    for (final cita in citas) {
      if (ocupadoHasta != null && cita.inicioMinutos - ocupadoHasta >= 60) {
        widgets.add(_Hueco(minutos: cita.inicioMinutos - ocupadoHasta));
      }
      ocupadoHasta = max(ocupadoHasta ?? 0, cita.finMinutos);
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: _TarjetaAgenda(cita: cita, idNegocio: widget.idNegocio),
        ),
      );
    }
    return widgets;
  }
}

class _SelectorFecha extends StatelessWidget {
  final CalendarioViewModel vm;
  final int idNegocio;

  const _SelectorFecha({required this.vm, required this.idNegocio});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final periodo = vm.vistaMes ? 'Mes' : 'Semana';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '$periodo anterior',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => vm.vistaMes
                    ? vm.mesAnterior(idNegocio)
                    : vm.semanaAnterior(idNegocio),
              ),
              Expanded(
                child: Text(
                  formatMes(vm.fechaSeleccionada),
                  textAlign: TextAlign.center,
                  style: text.titleMedium,
                ),
              ),
              IconButton(
                tooltip: '$periodo siguiente',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => vm.vistaMes
                    ? vm.mesSiguiente(idNegocio)
                    : vm.semanaSiguiente(idNegocio),
              ),
            ],
          ),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final letra in ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
                  Expanded(
                    child: Text(
                      letra,
                      textAlign: TextAlign.center,
                      style: text.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          for (final semana in vm.semanas)
            Row(
              children: [
                for (final dia in semana)
                  Expanded(
                    child: _Dia(
                      dia: dia,
                      seleccionado: dia == vm.fechaSeleccionada,
                      deOtroMes: dia.month != vm.fechaSeleccionada.month,
                      onTap: () => vm.cambiarFecha(dia, idNegocio),
                    ),
                  ),
              ],
            ),
          TextButton.icon(
            onPressed: vm.alternarVista,
            icon: Icon(
              vm.vistaMes
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
            ),
            label: Text(vm.vistaMes ? 'Ver semana' : 'Ver mes'),
          ),
        ],
      ),
    );
  }
}

class _Dia extends StatelessWidget {
  final DateTime dia;
  final bool seleccionado;
  final bool deOtroMes;
  final VoidCallback onTap;

  const _Dia({
    required this.dia,
    required this.seleccionado,
    required this.deOtroMes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final n = context.select((CitasAdminViewModel vm) => vm.citasDelDia(dia));
    final hoy = DateTime.now();
    final esHoy = dia == DateTime(hoy.year, hoy.month, hoy.day);
    final color = seleccionado
        ? Theme.of(context).colorScheme.onPrimary
        : esHoy
        ? AppColors.primary
        : deOtroMes
        ? AppColors.textSecondary
        : AppColors.text;

    return Semantics(
      button: true,
      selected: seleccionado,
      label:
          '${formatFechaRelativa(dia)}, '
          '${n == 0 ? 'sin citas' : contarCitas(n)}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: seleccionado ? AppColors.primary : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: esHoy && !seleccionado
              ? const BorderSide(color: AppColors.primary)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${dia.day}',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: color),
                  ),
                ),
                // Punto: ese día hay citas.
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: n > 0 ? color : Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hueco extends StatelessWidget {
  final int minutos;
  const _Hueco({required this.minutos});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AppSpacing.xs,
      bottom: AppSpacing.md - AppSpacing.xs,
    ),
    child: Text(
      '${formatDuracion(minutos)} sin citas',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall,
    ),
  );
}

class _TarjetaAgenda extends StatelessWidget {
  final CalendarioCitaEntity cita;
  final int idNegocio;

  const _TarjetaAgenda({required this.cita, required this.idNegocio});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
              Text(
                '${formatHora(cita.hora)} – ${formatHora(cita.horaFin)}',
                style: text.titleSmall,
              ),
              StatusChip(cita.estado),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              AvatarPersona(nombre: cita.nombreCliente, foto: cita.fotoCliente),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cita.nombreCliente, style: text.titleSmall),
                    Text(
                      cita.servicioPrincipal,
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
