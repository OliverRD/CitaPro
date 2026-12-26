import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/form_validators.dart';
import '../viewmodels/login_viewmodel.dart';
import 'recuperar_contrasena_view.dart';
import 'register_screen.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final viewModel = context.read<LoginViewModel>();
    final exito = await viewModel.login(
      _emailController.text,
      _passwordController.text,
    );
    if (!exito || !mounted) return;
    TextInput.finishAutofillContext();
    goToHome(context, viewModel.idRol);
  }

  Future<void> _loginConGoogle() async {
    FocusScope.of(context).unfocus();
    final viewModel = context.read<LoginViewModel>();
    final exito = await viewModel.loginWithGoogle();
    if (exito && mounted) goToHome(context, viewModel.idRol);
  }

  void _abrirRegistro() {
    context.read<LoginViewModel>().clearError();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  void _recuperarContrasena() {
    context.read<LoginViewModel>().clearError();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            RecuperarContrasenaView(correoInicial: _emailController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LoginViewModel>();
    final cargando = viewModel.isLoading;

    return Scaffold(
      body: FormPage(
        children: [
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Image.asset(
                'assets/SVG.png',
                width: 40,
                height: 40,
                cacheWidth: 160,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'CitaPro',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          const PageHeading(
            title: 'Inicia sesión',
            subtitle: 'Entra para reservar y gestionar tus citas.',
          ),
          const SizedBox(height: AppSpacing.xl),
          Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                children: [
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
                    validator: (valor) =>
                        (valor ?? '').isEmpty ? 'Escribe tu contraseña.' : null,
                    onSubmitted: _login,
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: cargando ? null : _recuperarContrasena,
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (viewModel.errorMessage.isNotEmpty)
            FormErrorBox(viewModel.errorMessage),
          PrimaryButton(
            label: 'Iniciar sesión',
            loading: cargando && !viewModel.isGoogleLoading,
            onPressed: cargando ? null : _login,
          ),
          const SizedBox(height: AppSpacing.lg),
          GoogleSection(
            loading: viewModel.isGoogleLoading,
            onPressed: cargando ? null : _loginConGoogle,
          ),
          const SizedBox(height: AppSpacing.lg),
          AuthSwitchLink(
            question: '¿No tienes cuenta?',
            action: 'Crear cuenta',
            onPressed: cargando ? null : _abrirRegistro,
          ),
        ],
      ),
    );
  }
}
