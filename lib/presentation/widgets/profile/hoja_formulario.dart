import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Abre [hoja] como panel inferior. Devuelve true si se guardó.
Future<bool> abrirHojaFormulario(BuildContext context, Widget hoja) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => hoja,
    ) ??
    false;

/// Formulario en panel inferior: valida, evita el doble envío, muestra el
/// error sin perder lo escrito y se cierra con true al guardar.
class HojaFormulario extends StatefulWidget {
  final String titulo;
  final String botonGuardar;
  final List<Widget> campos;

  /// Devuelve null si salió bien, o el mensaje de error.
  final Future<String?> Function() onGuardar;

  const HojaFormulario({
    super.key,
    required this.titulo,
    required this.campos,
    required this.onGuardar,
    this.botonGuardar = 'Guardar cambios',
  });

  @override
  State<HojaFormulario> createState() => _HojaFormularioState();
}

class _HojaFormularioState extends State<HojaFormulario> {
  final _formKey = GlobalKey<FormState>();
  bool _guardando = false;
  String? _error;

  Future<void> _guardar() async {
    if (_guardando || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await widget.onGuardar();
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _guardando = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(widget.titulo, style: text.titleLarge),
              ),
              for (final campo in widget.campos) ...[
                const SizedBox(height: AppSpacing.md),
                campo,
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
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
                          _error!,
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: widget.botonGuardar,
                loading: _guardando,
                onPressed: _guardar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
