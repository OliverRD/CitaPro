import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/form_validators.dart';
import '../viewmodels/recuperar_contrasena_viewmodel.dart';

/// Pide el correo y envía el enlace para crear otra contraseña.
class RecuperarContrasenaView extends StatefulWidget {
  final String correoInicial;

  const RecuperarContrasenaView({super.key, this.correoInicial = ''});

  @override
  State<RecuperarContrasenaView> createState() =>
      _RecuperarContrasenaViewState();
}

class _RecuperarContrasenaViewState extends State<RecuperarContrasenaView> {
  final _formKey = GlobalKey<FormState>();
  late final _correo = TextEditingController(text: widget.correoInicial.trim());
  late final _vm = RecuperarContrasenaViewModel(context.read<AuthRepository>());

  @override
  void dispose() {
    _correo.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _enviar() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    _vm.enviarEnlace(_correo.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => FormPage(
          children: _vm.correoEnviado == null ? _pedirCorreo() : _enviado(),
        ),
      ),
    );
  }

  List<Widget> _pedirCorreo() => [
    const PageHeading(
      title: 'Recupera tu contraseña',
      subtitle: 'Te enviaremos un enlace para crear una nueva.',
    ),
    const SizedBox(height: AppSpacing.xl),
    Form(
      key: _formKey,
      child: LabeledField(
        label: 'Correo electrónico',
        hint: 'nombre@correo.com',
        icon: Icons.mail_outline_rounded,
        controller: _correo,
        enabled: !_vm.isLoading,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.email],
        validator: FormValidators.correo,
        onSubmitted: (_) => _enviar(),
      ),
    ),
    if (_vm.errorMessage.isNotEmpty) FormErrorBox(_vm.errorMessage),
    PrimaryButton(
      label: 'Enviar enlace',
      loading: _vm.isLoading,
      onPressed: _enviar,
    ),
  ];

  List<Widget> _enviado() {
    final espera = _vm.segundosParaReenviar;
    return [
      Semantics(
        liveRegion: true,
        // No se confirma si la cuenta existe: revelaría quién usa CitaPro.
        child: PageHeading(
          title: 'Revisa tu correo',
          subtitle:
              'Si hay una cuenta con ${_vm.correoEnviado}, recibirás un enlace. '
              'Ábrelo en este mismo teléfono.',
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        '¿No llega? Mira también en correo no deseado.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: AppSpacing.xl),
      if (_vm.errorMessage.isNotEmpty) FormErrorBox(_vm.errorMessage),
      PrimaryButton(
        label: 'Volver a iniciar sesión',
        onPressed: () => Navigator.pop(context),
      ),
      const SizedBox(height: AppSpacing.sm),
      TextButton(
        onPressed: espera > 0 || _vm.isLoading
            ? null
            : () => _vm.enviarEnlace(_vm.correoEnviado!),
        child: Text(
          espera > 0 ? 'Enviar otra vez en $espera s' : 'Enviar otra vez',
        ),
      ),
      TextButton(
        onPressed: _vm.isLoading ? null : _vm.usarOtroCorreo,
        child: const Text('Usar otro correo'),
      ),
    ];
  }
}
