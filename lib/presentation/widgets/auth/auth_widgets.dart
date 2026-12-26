import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/views/admin_navigationscreen.dart';
import 'package:flutter_application_1/presentation/views/main_navigation_screen.dart';

/// Abre la pantalla principal del rol y descarta el acceso y el registro.
void goToHome(BuildContext context, int idRol) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(
      builder: (_) => idRol == 2
          ? const AdminNavigationScreen()
          : const MainNavigationScreen(),
    ),
    (_) => false,
  );
}

/// Contenido desplazable con ancho máximo cómodo para formularios.
class FormPage extends StatelessWidget {
  final List<Widget> children;

  const FormPage({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de pantalla con una frase de apoyo.
class PageHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const PageHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: text.headlineSmall)),
        const SizedBox(height: AppSpacing.sm),
        Text(
          subtitle,
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// Avance dentro del registro del negocio.
class StepProgress extends StatelessWidget {
  static const total = 3;
  final int step;

  const StepProgress(this.step, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Paso $step de $total',
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: step / total,
            minHeight: 6,
            color: AppColors.primary,
            backgroundColor: AppColors.border,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      ],
    );
  }
}

/// Campo de formulario con la etiqueta siempre visible.
class LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final IconData? icon;
  final Widget? suffix;
  final bool enabled;
  final bool obscure;
  final int maxLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;

  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.icon,
    this.suffix,
    this.enabled = true,
    this.obscure = false,
    this.maxLines = 1,
    this.maxLength,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.validator,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final esTextoLibre =
        !obscure &&
        keyboardType != TextInputType.emailAddress &&
        keyboardType != TextInputType.url;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: TextFormField(
        controller: controller,
        enabled: enabled,
        obscureText: obscure,
        autocorrect: esTextoLibre,
        enableSuggestions: esTextoLibre,
        minLines: maxLines > 1 ? maxLines : null,
        // Un campo multilínea crece con el texto en vez de recortarlo.
        maxLines: maxLines > 1 ? null : 1,
        maxLength: maxLength,
        keyboardType: keyboardType,
        textInputAction: maxLines > 1
            ? TextInputAction.newline
            : textInputAction,
        textCapitalization: textCapitalization,
        autofillHints: enabled ? autofillHints : null,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUnfocus,
        onFieldSubmitted: onSubmitted,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          labelText: label,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          // Flutter reduce la etiqueta al 75 %: 16 se ve como 12, el mínimo.
          floatingLabelStyle: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
          hintText: hint,
          helperText: helper,
          helperMaxLines: 4,
          errorMaxLines: 4,
          prefixIcon: icon == null ? null : Icon(icon),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}

/// Campo de contraseña con botón para mostrarla.
class PasswordField extends StatefulWidget {
  final String label;
  final TextInputAction textInputAction;
  final TextEditingController controller;
  final bool enabled;
  final bool isNew;
  final String? Function(String?) validator;
  final VoidCallback? onSubmitted;

  const PasswordField({
    super.key,
    required this.controller,
    required this.validator,
    this.enabled = true,
    this.label = 'Contraseña',
    this.textInputAction = TextInputAction.done,
    this.isNew = false,
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: widget.label,
      helper: widget.isNew ? 'Usa al menos 6 caracteres.' : null,
      controller: widget.controller,
      enabled: widget.enabled,
      obscure: _oculta,
      icon: Icons.lock_outline_rounded,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      validator: widget.validator,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      suffix: IconButton(
        tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
        onPressed: widget.enabled
            ? () => setState(() => _oculta = !_oculta)
            : null,
        icon: Icon(
          _oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        ),
      ),
    );
  }
}

/// Error del formulario, junto al botón que lo provocó.
class FormErrorBox extends StatelessWidget {
  final String message;

  const FormErrorBox(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 20,
              color: AppColors.danger,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: AppColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alternativa de acceso con Google, separada del formulario.
class GoogleSection extends StatelessWidget {
  final bool loading;
  final VoidCallback? onPressed;

  const GoogleSection({
    super.key,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text('o', style: text.bodySmall),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
          onPressed: loading ? null : onPressed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                const ExcludeSemantics(
                  child: FaIcon(FontAwesomeIcons.google, size: 18),
                ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  loading ? 'Esperando a Google' : 'Continuar con Google',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
        if (loading) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Completa el acceso en el navegador y vuelve a CitaPro.',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ],
      ],
    );
  }
}

/// Pregunta con enlace a la otra pantalla de acceso.
class AuthSwitchLink extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback? onPressed;

  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: Theme.of(context).textTheme.bodyMedium),
        TextButton(onPressed: onPressed, child: Text(action)),
      ],
    );
  }
}

/// Icono decorativo sobre un fondo suave.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;

  const IconBadge(
    this.icon, {
    super.key,
    this.color = AppColors.primaryDark,
    this.background = AppColors.primarySoft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}
