import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/data/models/booking_model.dart';
import 'package:flutter_application_1/presentation/viewmodels/booking_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/client/cita_card.dart';
import 'package:flutter_application_1/presentation/widgets/client/formato.dart';
import 'package:flutter_application_1/presentation/widgets/client/reserva_form.dart';
import 'package:provider/provider.dart';
import 'confirmation_screen.dart';
import 'reason_cancel_view.dart';

/// Citas próximas del cliente. Con [idNegocio] es el formulario para reservar
/// en ese negocio.
class BookingsView extends StatefulWidget {
  final int? idNegocio;
  final String? nombreNegocio;

  /// Lleva a la lista de negocios cuando aún no hay citas.
  final VoidCallback? onExplorar;

  const BookingsView({
    super.key,
    this.idNegocio,
    this.nombreNegocio,
    this.onExplorar,
  });

  @override
  State<BookingsView> createState() => _BookingsViewState();
}

class _BookingsViewState extends State<BookingsView> {
  @override
  void initState() {
    super.initState();
    final vm = context.read<BookingViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final idNegocio = widget.idNegocio;
      if (idNegocio == null) {
        vm.cargarMisCitas();
      } else {
        vm.prepararReserva(idNegocio);
      }
    });
  }

  void _verConfirmacion(Booking cita) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BookingConfirmationScreen(booking: cita),
      ),
    );
  }

  void _cancelar(Booking cita) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ReasonCancelView(
          businessName: cita.businessName,
          idCita: cita.idCita,
          fechaHora: formatoFechaHora(cita.date, cita.time),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final idNegocio = widget.idNegocio;
    if (idNegocio != null) {
      return ReservaForm(
        idNegocio: idNegocio,
        nombreNegocio: widget.nombreNegocio ?? 'Negocio',
        onExito: _verConfirmacion,
      );
    }

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Mis citas'),
      ),
      body: Consumer<BookingViewModel>(builder: (_, vm, _) => _cuerpo(vm)),
    );
  }

  Widget _cuerpo(BookingViewModel vm) {
    final citas = vm.upcomingBookings;
    if (vm.isLoading && citas.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(semanticsLabel: 'Cargando tus citas'),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.cargarMisCitas,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (vm.error != null)
            MessageState.error(title: vm.error!, onRetry: vm.cargarMisCitas)
          else if (citas.isEmpty)
            MessageState(
              icon: Icons.calendar_today_outlined,
              title: 'No tienes citas próximas',
              message: 'Elige un negocio en Inicio y reserva una cita.',
              actionLabel: 'Buscar negocios',
              onAction: widget.onExplorar,
            ),
          for (final cita in citas)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: CitaCard(
                cita: cita,
                accion: cita.cancelable
                    ? TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        onPressed: () => _cancelar(cita),
                        child: const Text('Cancelar cita'),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}
