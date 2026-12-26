import 'package:flutter/material.dart';
import 'package:flutter_application_1/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:flutter_application_1/presentation/viewmodels/profile_viewmodel.dart';
import 'hoja_formulario.dart';

class FormularioDatos extends StatefulWidget {
  final ProfileViewModel viewModel;

  const FormularioDatos(this.viewModel, {super.key});

  @override
  State<FormularioDatos> createState() => _FormularioDatosState();
}

class _FormularioDatosState extends State<FormularioDatos> {
  late final _nombre = TextEditingController(text: widget.viewModel.userName);
  late final _telefono = TextEditingController(
    text: widget.viewModel.userPhone,
  );

  @override
  void dispose() {
    _nombre.dispose();
    _telefono.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HojaFormulario(
    titulo: 'Editar tus datos',
    onGuardar: () => widget.viewModel.actualizarDatos(
      nombre: _nombre.text,
      telefono: _telefono.text,
    ),
    campos: [
      TextFormField(
        controller: _nombre,
        decoration: const InputDecoration(labelText: 'Nombre'),
        textCapitalization: TextCapitalization.words,
        autofillHints: const [AutofillHints.name],
        textInputAction: TextInputAction.next,
        validator: validarNombre,
      ),
      TextFormField(
        controller: _telefono,
        decoration: const InputDecoration(
          labelText: 'Teléfono (opcional)',
          errorMaxLines: 3,
        ),
        keyboardType: TextInputType.phone,
        autofillHints: const [AutofillHints.telephoneNumber],
        validator: validarTelefono,
      ),
    ],
  );
}

class FormularioContrasena extends StatefulWidget {
  final ProfileViewModel viewModel;

  const FormularioContrasena(this.viewModel, {super.key});

  @override
  State<FormularioContrasena> createState() => _FormularioContrasenaState();
}

class _FormularioContrasenaState extends State<FormularioContrasena> {
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _oculta = true;

  @override
  void dispose() {
    _actual.dispose();
    _nueva.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Widget _campo(
    String etiqueta,
    TextEditingController controller,
    FormFieldValidator<String> validator, {
    String? ayuda,
    bool esActual = false,
  }) => TextFormField(
    controller: controller,
    obscureText: _oculta,
    enableSuggestions: false,
    autocorrect: false,
    autofillHints: [
      esActual ? AutofillHints.password : AutofillHints.newPassword,
    ],
    textInputAction: controller == _confirmacion
        ? TextInputAction.done
        : TextInputAction.next,
    validator: validator,
    decoration: InputDecoration(
      labelText: etiqueta,
      helperText: ayuda,
      helperMaxLines: 3,
      errorMaxLines: 3,
    ),
  );

  @override
  Widget build(BuildContext context) => HojaFormulario(
    titulo: 'Cambiar contraseña',
    botonGuardar: 'Cambiar contraseña',
    onGuardar: () => widget.viewModel.cambiarContrasena(
      actual: _actual.text,
      nueva: _nueva.text,
    ),
    campos: [
      _campo(
        'Contraseña actual',
        _actual,
        (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña actual' : null,
        esActual: true,
      ),
      _campo(
        'Contraseña nueva',
        _nueva,
        (v) => validarNuevaContrasena(v, actual: _actual.text),
        ayuda: 'Al menos 6 caracteres',
      ),
      _campo(
        'Repite la nueva',
        _confirmacion,
        (v) => validarConfirmacion(v, nueva: _nueva.text),
      ),
      CheckboxListTile(
        value: !_oculta,
        onChanged: (v) => setState(() => _oculta = !(v ?? false)),
        title: const Text('Mostrar contraseñas'),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
      ),
    ],
  );
}

class FormularioNotasCliente extends StatefulWidget {
  final ClientesViewModel viewModel;
  final int idNegocio;

  const FormularioNotasCliente(
    this.viewModel, {
    super.key,
    required this.idNegocio,
  });

  @override
  State<FormularioNotasCliente> createState() => _FormularioNotasClienteState();
}

class _FormularioNotasClienteState extends State<FormularioNotasCliente> {
  late final _cliente = widget.viewModel.clienteSeleccionado;
  late final _alergias = TextEditingController(text: _cliente?.alergias);
  late final _preferencias = TextEditingController(
    text: _cliente?.preferencias,
  );
  late final _observaciones = TextEditingController(
    text: _cliente?.observaciones,
  );

  @override
  void dispose() {
    _alergias.dispose();
    _preferencias.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  Widget _campo(String etiqueta, TextEditingController c, String ejemplo) =>
      TextFormField(
        controller: c,
        minLines: 1,
        maxLines: 4,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: etiqueta, hintText: ejemplo),
      );

  @override
  Widget build(BuildContext context) => HojaFormulario(
    titulo: 'Editar ficha',
    onGuardar: () async {
      final guardado = await widget.viewModel.guardarPerfil(
        widget.idNegocio,
        alergias: _alergias.text,
        preferencias: _preferencias.text,
        observaciones: _observaciones.text,
      );
      return guardado
          ? null
          : 'No pudimos guardar la ficha. Revisa tu conexión e inténtalo de nuevo.';
    },
    campos: [
      _campo('Alergias', _alergias, 'Ej.: látex, tintes con amoníaco'),
      _campo('Preferencias', _preferencias, 'Ej.: corte bajo a los lados'),
      _campo('Observaciones', _observaciones, 'Ej.: suele llegar temprano'),
    ],
  );
}
