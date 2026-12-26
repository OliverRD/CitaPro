import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/data/models/booking_model.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/client/formato.dart';
import 'main_navigation_screen.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final Booking booking;

  const BookingConfirmationScreen({super.key, required this.booking});

  void _irA(BuildContext context, int pestana) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigationScreen(initialIndex: pestana),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pendiente = booking.status == 'pendiente';
    final datos = [
      ('Fecha y hora', formatoFechaHora(booking.date, booking.time)),
      ('Negocio', booking.businessName),
      ('Servicios', booking.serviceName),
      ('Profesional', booking.nombreProfesional),
      ('Total', formatoPrecio(booking.total)),
      ('Número de cita', '${booking.idCita}'),
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const SizedBox(height: AppSpacing.lg),
            const Icon(
              Icons.check_circle_rounded,
              size: 64,
              color: AppColors.success,
            ),
            const SizedBox(height: AppSpacing.md),
            Semantics(
              header: true,
              child: Text(
                pendiente ? 'Solicitud enviada' : 'Cita reservada',
                textAlign: TextAlign.center,
                style: text.headlineSmall,
              ),
            ),
            if (pendiente) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${booking.businessName} debe confirmarla. '
                'Consulta el estado en Mis citas.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(booking.status),
                  for (final (etiqueta, valor) in datos) ...[
                    const SizedBox(height: AppSpacing.md),
                    MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(etiqueta, style: text.bodySmall),
                          Text(valor, style: text.titleSmall),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Ver mis citas',
              onPressed: () => _irA(context, MainNavigationScreen.citas),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => _irA(context, MainNavigationScreen.inicio),
              child: const Text('Volver al inicio'),
            ),
          ],
        ),
      ),
    );
  }
}
