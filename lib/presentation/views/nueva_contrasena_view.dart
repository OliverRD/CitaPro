import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import '../viewmodels/recuperar_contrasena_viewmodel.dart';
import 'login_view.dart';

/// Se abre desde el enlace del correo. Al terminar hay que iniciar sesión.
class NuevaContrasenaView extends StatefulWidget {
  const NuevaContrasenaView({super.key});

  @override
  State<NuevaContrasenaView> createState() => _NuevaContrasenaViewState();
}

class _NuevaContrasenaViewState extends State<NuevaContrasenaView> {
  final _formKey = GlobalKey<FormState>();
  final _nueva = TextEditingController();
  final _repetida = TextEditingController();
  late final _vm = RecuperarContrasenaViewModel(context.read<AuthRepository>());

  @override
  void dispose() {
    _nueva.dispose();
    _repetida.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!await _vm.guardarContrasena(_nueva.text) || !mounted) return;
    showAppSnack(context, 'Contraseña cambiada. Entra con la nueva.');
    _irAlAcceso();
  }

  Future<void> _cancelar() async {
    if (_vm.isLoading) return;
    await _vm.cancelar();
    if (mounted) _irAlAcceso();
  }

  void _irAlAcceso() => Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginView()),
    (_) => false,
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancelar();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Cancelar',
            onPressed: _cancelar,
            icon: const Icon(Icons.close_rounded),
          ),
        ),
        body: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) => FormPage(
            children: [
              const PageHeading(
                title: 'Crea una contraseña nueva',
                subtitle: 'Después iniciarás sesión con ella.',
              ),
              const SizedBox(height: AppSpacing.xl),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    PasswordField(
                      label: 'Contraseña nueva',
                      controller: _nueva,
                      enabled: !_vm.isLoading,
                      isNew: true,
                      textInputAction: TextInputAction.next,
                      validator: (valor) => (valor ?? '').length < 6
                          ? 'Usa al menos 6 caracteres.'
                          : null,
                    ),
                    PasswordField(
                      label: 'Repite la contraseña',
                      controller: _repetida,
                      enabled: !_vm.isLoading,
                      validator: (valor) => valor != _nueva.text
                          ? 'Las contraseñas no coinciden.'
                          : null,
                      onSubmitted: _guardar,
                    ),
                  ],
                ),
              ),
              if (_vm.errorMessage.isNotEmpty) FormErrorBox(_vm.errorMessage),
              PrimaryButton(
                label: 'Guardar contraseña',
                loading: _vm.isLoading,
                onPressed: _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
