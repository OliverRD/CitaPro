import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/data/models/booking_model.dart';
import 'package:flutter_application_1/presentation/viewmodels/booking_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:provider/provider.dart';
import 'aviso.dart';
import 'formato.dart';

/// Pantalla para reservar en un negocio: servicios, profesional, fecha y hora.
class ReservaForm extends StatelessWidget {
  final int idNegocio;
  final String nombreNegocio;
  final ValueChanged<Booking> onExito;

  const ReservaForm({
    super.key,
    required this.idNegocio,
    required this.nombreNegocio,
    required this.onExito,
  });

  Future<void> _elegirFecha(BuildContext context, BookingViewModel vm) async {
    final ahora = ahoraEnRD();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final elegida = vm.fechaSeleccionada;
    final fecha = await showDatePicker(
      context: context,
      initialDate: elegida == null || elegida.isBefore(hoy) ? hoy : elegida,
      firstDate: hoy,
      lastDate: DateTime(hoy.year + 1, hoy.month, hoy.day),
      helpText: 'Elige la fecha',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );
    if (fecha != null) vm.seleccionarFecha(fecha);
  }

  Future<void> _elegirHora(BuildContext context, BookingViewModel vm) async {
    final hora = await showTimePicker(
      context: context,
      initialTime:
          vm.horaSeleccionada ??
          TimeOfDay(hour: (ahoraEnRD().hour + 1) % 24, minute: 0),
      helpText: 'Elige la hora',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minutos',
      errorInvalidText: 'Escribe una hora válida',
    );
    if (hora != null) vm.seleccionarHora(hora);
  }

  Future<void> _guardar(BuildContext context, BookingViewModel vm) async {
    final cita = await vm.guardarCita(idNegocio, nombreNegocio);
    if (cita != null && context.mounted) onExito(cita);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Consumer<BookingViewModel>(
      builder: (context, vm, _) {
        final fecha = vm.fechaSeleccionada;
        final hora = vm.horaSeleccionada;
        return PopScope(
          canPop: !vm.isGuardando,
          child: Scaffold(
            appBar: AppBar(title: const Text('Reservar cita')),
            body: AbsorbPointer(
              absorbing: vm.isGuardando,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Text(nombreNegocio, style: text.headlineSmall),
                  const SizedBox(height: AppSpacing.lg),
                  const SectionTitle('Servicios'),
                  const SizedBox(height: AppSpacing.sm),
                  _servicios(vm),
                  const SizedBox(height: AppSpacing.lg),
                  const SectionTitle('Profesional'),
                  const SizedBox(height: AppSpacing.sm),
                  _profesionales(vm),
                  const SizedBox(height: AppSpacing.lg),
                  const SectionTitle('Fecha y hora'),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _Selector(
                          icono: Icons.calendar_today_outlined,
                          etiqueta: 'Fecha',
                          valor: fecha == null
                              ? null
                              : formatoFecha(fechaIso(fecha)),
                          onTap: () => _elegirFecha(context, vm),
                        ),
                        const Divider(),
                        _Selector(
                          icono: Icons.schedule_rounded,
                          etiqueta: 'Hora',
                          valor: hora == null
                              ? null
                              : formatoHora(
                                  '${hora.hour}:'
                                  '${hora.minute.toString().padLeft(2, '0')}',
                                ),
                          onTap: () => _elegirHora(context, vm),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _disponibilidad(vm),
                ],
              ),
            ),
            bottomNavigationBar: _BarraReserva(
              vm: vm,
              onReservar: () => _guardar(context, vm),
            ),
          ),
        );
      },
    );
  }

  Widget _servicios(BookingViewModel vm) {
    if (vm.isLoadingServicios) return const _Cargando('Cargando servicios');
    if (vm.errorServicios != null) {
      return Aviso(
        vm.errorServicios!,
        tipo: TipoAviso.error,
        accion: 'Reintentar',
        onAccion: () => vm.cargarServicios(idNegocio),
      );
    }
    if (vm.serviciosDisponibles.isEmpty) {
      return const Aviso('Este negocio aún no tiene servicios para reservar.');
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, s) in vm.serviciosDisponibles.indexed) ...[
            if (i > 0) const Divider(),
            CheckboxListTile(
              value: vm.serviciosSeleccionados.any(
                (sel) => sel['id_servicio'] == s['id_servicio'],
              ),
              onChanged: (_) => vm.toggleServicio(s),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(s['nombre'] as String? ?? 'Servicio'),
              subtitle: Text(
                '${formatoPrecio(s['precio'] as num? ?? 0)} · '
                '${s['duracion'] ?? 30} min',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _profesionales(BookingViewModel vm) {
    if (vm.isLoadingProfesionales) {
      return const _Cargando('Cargando profesionales');
    }
    if (vm.errorProfesionales != null) {
      return Aviso(
        vm.errorProfesionales!,
        tipo: TipoAviso.error,
        accion: 'Reintentar',
        onAccion: () => vm.cargarProfesionales(idNegocio),
      );
    }
    if (vm.profesionalesDisponibles.isEmpty) {
      return const Aviso('Este negocio aún no tiene profesionales.');
    }
    return AppCard(
      padding: EdgeInsets.zero,
      child: RadioGroup<Map<String, dynamic>>(
        groupValue: vm.profesionalSeleccionado,
        onChanged: (p) {
          if (p != null) vm.seleccionarProfesional(p);
        },
        child: Column(
          children: [
            for (final (i, p) in vm.profesionalesDisponibles.indexed) ...[
              if (i > 0) const Divider(),
              RadioListTile<Map<String, dynamic>>(
                value: p,
                title: Text(
                  p['usuarios']?['nombreUser'] as String? ?? 'Profesional',
                ),
                subtitle: switch (p['especialidad']) {
                  final String e when e.trim().isNotEmpty => Text(e),
                  _ => null,
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _disponibilidad(BookingViewModel vm) {
    if (vm.isValidando) return const _Cargando('Comprobando el horario');
    if (vm.errorFormulario != null) {
      return Aviso(
        vm.errorFormulario!,
        tipo: TipoAviso.error,
        accion: vm.validacionFallida ? 'Reintentar' : null,
        onAccion: vm.validarDisponibilidad,
      );
    }
    if (vm.profesionalOcupado) {
      return const Aviso(
        'El profesional no está disponible a esa hora. Prueba otra hora u otro profesional.',
        tipo: TipoAviso.error,
      );
    }
    if (vm.disponibilidadVerificada) {
      return const Aviso('Horario disponible.', tipo: TipoAviso.exito);
    }
    return const SizedBox.shrink();
  }
}

class _Cargando extends StatelessWidget {
  final String texto;

  const _Cargando(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text('$texto…')),
        ],
      ),
    );
  }
}

class _Selector extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final String? valor;
  final VoidCallback onTap;

  const _Selector({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      minTileHeight: 64,
      leading: Icon(icono),
      title: Text(etiqueta, style: text.bodySmall),
      subtitle: Text(
        valor ?? 'Elegir',
        style: valor == null
            ? text.bodyLarge?.copyWith(color: AppColors.textSecondary)
            : text.titleMedium,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

/// Total y botón siempre a la vista. Si falta algo, dice qué.
class _BarraReserva extends StatelessWidget {
  final BookingViewModel vm;
  final VoidCallback onReservar;

  const _BarraReserva({required this.vm, required this.onReservar});

  String? get _falta {
    if (vm.serviciosSeleccionados.isEmpty) return 'Elige al menos un servicio';
    if (vm.profesionalSeleccionado == null) return 'Elige un profesional';
    if (vm.fechaSeleccionada == null) return 'Elige la fecha';
    if (vm.horaSeleccionada == null) return 'Elige la hora';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final n = vm.serviciosSeleccionados.length;
    final falta = _falta;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (n > 0)
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    children: [
                      Text(
                        '$n ${n == 1 ? 'servicio' : 'servicios'} · '
                        '${vm.duracionTotal} min',
                        style: text.bodyMedium,
                      ),
                      Text(
                        formatoPrecio(vm.totalCalculado),
                        style: text.titleMedium,
                      ),
                    ],
                  ),
                ),
              if (falta != null) Text(falta, style: text.bodySmall),
              const SizedBox(height: AppSpacing.sm),
              PrimaryButton(
                label: 'Solicitar cita',
                loading: vm.isGuardando,
                onPressed: vm.formularioValido ? onReservar : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
