import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/form_validators.dart';
import '../../domain/repositories/auth_repository.dart';
import '../viewmodels/login_viewmodel.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _cedulaController = TextEditingController();
  final _cellphoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  String _error = '';

  @override
  void dispose() {
    _nameController.dispose();
    _cedulaController.dispose();
    _cellphoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    if (_isLoading) return;
    context.read<LoginViewModel>().clearError();
    if (!_formKey.currentState!.validate()) {
      setState(() => _error = 'Revisa los campos marcados.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      await context.read<AuthRepository>().signUp(
        name: _nameController.text.trim(),
        cedula: _cedulaController.text.trim(),
        cellphone: FormValidators.limpiarTelefono(_cellphoneController.text),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      TextInput.finishAutofillContext();

      // Sin confirmación por correo, Supabase ya deja la sesión abierta.
      if (Supabase.instance.client.auth.currentSession != null) {
        goToHome(context, 1);
        return;
      }
      showAppSnack(
        context,
        'Cuenta creada. Confírmala desde tu correo y luego inicia sesión.',
      );
      Navigator.pop(context);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      debugPrint('Error inesperado en el registro: ${e.runtimeType}');
      if (mounted) {
        setState(
          () => _error = 'No pudimos crear tu cuenta. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _registrarConGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = '');
    final viewModel = context.read<LoginViewModel>();
    final exito = await viewModel.loginWithGoogle();
    if (exito && mounted) goToHome(context, viewModel.idRol);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LoginViewModel>();
    final cargando = _isLoading || viewModel.isLoading;
    final error = _error.isNotEmpty ? _error : viewModel.errorMessage;

    return PopScope(
      canPop: !cargando,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) viewModel.clearError();
      },
      child: Scaffold(
        appBar: AppBar(),
        body: FormPage(
          children: [
            const PageHeading(
              title: 'Crea tu cuenta',
              subtitle: 'Usaremos estos datos para gestionar tus citas.',
            ),
            const SizedBox(height: AppSpacing.xl),
            Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionTitle('Tus datos'),
                    const SizedBox(height: AppSpacing.md),
                    LabeledField(
                      label: 'Nombre completo',
                      hint: 'Juan Ramos',
                      icon: Icons.person_outline_rounded,
                      controller: _nameController,
                      enabled: !cargando,
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      validator: FormValidators.requerido(
                        'Escribe tu nombre completo.',
                      ),
                    ),
                    LabeledField(
                      label: 'Cédula',
                      hint: '001-1234567-8',
                      icon: Icons.badge_outlined,
                      controller: _cedulaController,
                      enabled: !cargando,
                      keyboardType: TextInputType.datetime,
                      validator: FormValidators.cedula,
                    ),
                    LabeledField(
                      label: 'Celular',
                      hint: '829 123 4567',
                      icon: Icons.phone_outlined,
                      controller: _cellphoneController,
                      enabled: !cargando,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: FormValidators.telefono,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const SectionTitle('Datos de acceso'),
                    const SizedBox(height: AppSpacing.md),
                    LabeledField(
                      label: 'Correo electrónico',
                      hint: 'nombre@correo.com',
                      icon: Icons.mail_outline_rounded,
                      controller: _emailController,
                      enabled: !cargando,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      validator: FormValidators.correo,
                    ),
                    PasswordField(
                      controller: _passwordController,
                      enabled: !cargando,
                      isNew: true,
                      validator: (valor) => (valor ?? '').length < 6
                          ? 'Usa al menos 6 caracteres.'
                          : null,
                    ),
                    _CampoTerminos(enabled: !cargando),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (error.isNotEmpty) FormErrorBox(error),
            PrimaryButton(
              label: 'Crear cuenta',
              loading: _isLoading,
              onPressed: cargando ? null : _registrar,
            ),
            const SizedBox(height: AppSpacing.lg),
            GoogleSection(
              loading: viewModel.isGoogleLoading,
              onPressed: cargando ? null : _registrarConGoogle,
            ),
            const SizedBox(height: AppSpacing.lg),
            AuthSwitchLink(
              question: '¿Ya tienes cuenta?',
              action: 'Iniciar sesión',
              onPressed: cargando ? null : () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Aceptación obligatoria de los términos, con su error debajo.
class _CampoTerminos extends StatelessWidget {
  final bool enabled;

  const _CampoTerminos({required this.enabled});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FormField<bool>(
      initialValue: false,
      validator: (valor) => valor == true
          ? null
          : 'Acepta los términos y la política para crear tu cuenta.',
      builder: (campo) => CheckboxListTile(
        value: campo.value,
        enabled: enabled,
        isError: campo.hasError,
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        onChanged: (valor) {
          campo.didChange(valor);
          if (campo.hasError) campo.validate();
        },
        // TODO: enlazar los documentos cuando estén publicados.
        title: Text(
          'Acepto los términos de servicio y la política de privacidad.',
          style: text.bodyMedium,
        ),
        subtitle: campo.hasError
            ? Text(
                campo.errorText!,
                style: text.bodySmall?.copyWith(color: AppColors.danger),
              )
            : null,
      ),
    );
  }
}
