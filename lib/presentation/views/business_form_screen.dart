import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/viewmodels/solicitud_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/form_validators.dart';

class BusinessFormScreen extends StatefulWidget {
  final int idCategoria;

  const BusinessFormScreen({super.key, required this.idCategoria});

  @override
  State<BusinessFormScreen> createState() => _BusinessFormScreenState();
}

class _BusinessFormScreenState extends State<BusinessFormScreen> {
  final _viewModel = SolicitudViewModel();
  bool _enUbicacion = false;

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _volverAlInicio() =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  /// Atrás del sistema y de la barra: vuelve al paso anterior o avisa antes de
  /// perder lo escrito.
  Future<void> _alVolver(bool didPop, Object? _) async {
    if (didPop || _viewModel.isLoading) return;
    if (_viewModel.enviado) return _volverAlInicio();
    if (_enUbicacion) return setState(() => _enUbicacion = false);

    if (_viewModel.tieneDatos) {
      final salir = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('¿Salir del registro?'),
          content: const Text('Perderás los datos que escribiste.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Salir'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Seguir aquí'),
            ),
          ],
        ),
      );
      if (salir != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: _alVolver,
        child: Consumer<SolicitudViewModel>(
          builder: (context, vm, _) => Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !vm.enviado,
              title: const Text('Tu negocio'),
            ),
            body: vm.enviado
                ? _Enviada(onVolver: _volverAlInicio)
                : _enUbicacion
                ? _PasoUbicacion(
                    key: const ValueKey('ubicacion'),
                    onEnviar: () =>
                        vm.enviarSolicitud(idCategoria: widget.idCategoria),
                  )
                : _PasoDatos(
                    key: const ValueKey('datos'),
                    onContinuar: () => setState(() => _enUbicacion = true),
                  ),
          ),
        ),
      ),
    );
  }
}

class _PasoDatos extends StatefulWidget {
  final VoidCallback onContinuar;

  const _PasoDatos({super.key, required this.onContinuar});

  @override
  State<_PasoDatos> createState() => _PasoDatosState();
}

class _PasoDatosState extends State<_PasoDatos> {
  final _formKey = GlobalKey<FormState>();
  bool _incompleto = false;

  void _continuar() {
    final valido = _formKey.currentState!.validate();
    setState(() => _incompleto = !valido);
    if (!valido) return;
    FocusScope.of(context).unfocus();
    widget.onContinuar();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<SolicitudViewModel>();

    return Form(
      key: _formKey,
      child: FormPage(
        children: [
          const StepProgress(2),
          const SizedBox(height: AppSpacing.lg),
          const PageHeading(
            title: 'Háblanos de tu negocio',
            subtitle: 'Tus clientes verán estos datos en tu perfil.',
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledField(
            label: 'Nombre del negocio',
            hint: 'Barbería El Maestro',
            controller: vm.nombreController,
            textCapitalization: TextCapitalization.words,
            validator: FormValidators.requerido(
              'Escribe el nombre del negocio.',
            ),
          ),
          LabeledField(
            label: 'Descripción',
            hint: 'Servicios y especialidades',
            helper: 'Entre 20 y 200 caracteres.',
            controller: vm.descripcionController,
            maxLines: 3,
            maxLength: 200,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            validator: (valor) => (valor ?? '').trim().length < 20
                ? 'Escribe al menos 20 caracteres.'
                : null,
          ),
          LabeledField(
            label: 'Teléfono (opcional)',
            hint: '829 123 4567',
            controller: vm.telefonoController,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            validator: FormValidators.telefonoOpcional,
          ),
          ExpansionTile(
            title: Text(
              'Redes sociales (opcional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            // Sigue en el formulario al plegarse para validar WhatsApp.
            maintainState: true,
            shape: const Border(),
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(top: AppSpacing.sm),
            children: [
              LabeledField(
                label: 'Instagram',
                hint: 'instagram.com/tu_negocio',
                controller: vm.instagramController,
                keyboardType: TextInputType.url,
              ),
              LabeledField(
                label: 'Facebook',
                hint: 'facebook.com/tu_negocio',
                controller: vm.facebookController,
                keyboardType: TextInputType.url,
              ),
              LabeledField(
                label: 'WhatsApp',
                hint: '829 123 4567',
                controller: vm.whatsappController,
                keyboardType: TextInputType.phone,
                validator: FormValidators.telefonoOpcional,
              ),
              LabeledField(
                label: 'TikTok o sitio web',
                hint: 'tiktok.com/@tu_negocio',
                controller: vm.tiktokController,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_incompleto) const FormErrorBox('Revisa los campos marcados.'),
          PrimaryButton(label: 'Continuar', onPressed: _continuar),
        ],
      ),
    );
  }
}

class _PasoUbicacion extends StatefulWidget {
  final VoidCallback onEnviar;

  const _PasoUbicacion({super.key, required this.onEnviar});

  @override
  State<_PasoUbicacion> createState() => _PasoUbicacionState();
}

class _PasoUbicacionState extends State<_PasoUbicacion> {
  final _formKey = GlobalKey<FormState>();

  void _enviar() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.onEnviar();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SolicitudViewModel>();
    final activo = !vm.isLoading;

    return Form(
      key: _formKey,
      child: FormPage(
        children: [
          const StepProgress(3),
          const SizedBox(height: AppSpacing.lg),
          const PageHeading(
            title: '¿Dónde está tu negocio?',
            subtitle: 'Así tus clientes sabrán cómo llegar.',
          ),
          const SizedBox(height: AppSpacing.xl),
          LabeledField(
            label: 'Dirección',
            hint: 'Calle, número y sector',
            controller: vm.direccionController,
            enabled: activo,
            textCapitalization: TextCapitalization.sentences,
            autofillHints: const [AutofillHints.fullStreetAddress],
            validator: FormValidators.requerido('Escribe la dirección.'),
          ),
          LabeledField(
            label: 'Ciudad',
            hint: 'Santiago de los Caballeros',
            controller: vm.ciudadController,
            enabled: activo,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.addressCity],
            validator: FormValidators.requerido('Escribe la ciudad.'),
          ),
          LabeledField(
            label: 'Provincia',
            hint: 'Santiago',
            controller: vm.provinciaController,
            enabled: activo,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.addressState],
            validator: FormValidators.requerido('Escribe la provincia.'),
          ),
          LabeledField(
            label: 'Referencia (opcional)',
            hint: 'Frente al parque central',
            controller: vm.referenciaController,
            enabled: activo,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (vm.error != null) FormErrorBox(vm.error!),
          PrimaryButton(
            label: 'Enviar solicitud',
            loading: vm.isLoading,
            onPressed: _enviar,
          ),
        ],
      ),
    );
  }
}

class _Enviada extends StatelessWidget {
  final VoidCallback onVolver;

  const _Enviada({required this.onVolver});

  @override
  Widget build(BuildContext context) {
    return FormPage(
      children: [
        const SizedBox(height: AppSpacing.xl),
        const Icon(
          Icons.check_circle_outline_rounded,
          size: 56,
          color: AppColors.success,
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          liveRegion: true,
          child: const PageHeading(
            title: 'Solicitud enviada',
            subtitle:
                'Revisaremos los datos de tu negocio antes de activarlo en '
                'CitaPro.',
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: 'Volver al inicio', onPressed: onVolver),
      ],
    );
  }
}
