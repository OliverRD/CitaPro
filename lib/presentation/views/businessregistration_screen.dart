import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/captcha_dialog.dart';
import 'package:flutter_application_1/presentation/views/category_screen.dart';

class BusinessIntroView extends StatelessWidget {
  const BusinessIntroView({super.key});

  /// Pide el captcha antes de abrir el registro.
  void _validarAcceso(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => CaptchaDialog(
        // TODO: enviar el token a un servidor (por ejemplo, una Edge Function)
        // y validarlo con siteverify. Comprobarlo solo en la app no protege.
        onVerified: (_) {
          if (!context.mounted) return;
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CategoryScreen()),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: FormPage(
        children: [
          SvgPicture.asset(
            'assets/images/undraw_mobile-application_uc2q.svg',
            height: 160,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          const PageHeading(
            title: 'Registra tu negocio en CitaPro',
            subtitle: 'Recibe reservas y lleva tu agenda desde el celular.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const FeatureCard(
            title: 'Recibe reservas',
            description: 'Tus clientes eligen servicio, día y hora en la app.',
            icon: Icons.event_available_outlined,
          ),
          const FeatureCard(
            title: 'Organiza tu agenda',
            description:
                'Consulta y gestiona todas tus citas en un calendario.',
            icon: Icons.calendar_month_outlined,
          ),
          const FeatureCard(
            title: 'Conoce a tus clientes',
            description: 'Ten a mano la lista de quienes reservan contigo.',
            icon: Icons.people_outline_rounded,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Son tres pasos: categoría, datos y ubicación. Después revisaremos '
            'tu solicitud.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'Comenzar registro',
            onPressed: () => _validarAcceso(context),
          ),
        ],
      ),
    );
  }
}

/// Ventaja con icono. Es informativa, no se puede pulsar.
class FeatureCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const FeatureCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.iconColor = AppColors.primaryDark,
    this.iconBg = AppColors.primarySoft,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconBadge(icon, color: iconColor, background: iconBg),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleSmall),
                  Text(
                    description,
                    style: text.bodyMedium?.copyWith(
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
