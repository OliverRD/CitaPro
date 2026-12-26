import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Pide el motivo del rechazo. Devuelve null si se cierra sin rechazar.
Future<String?> pedirMotivoRechazo(BuildContext context, String cliente) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RechazarCitaSheet(cliente: cliente),
    );

class _RechazarCitaSheet extends StatefulWidget {
  final String cliente;
  const _RechazarCitaSheet({required this.cliente});

  @override
  State<_RechazarCitaSheet> createState() => _RechazarCitaSheetState();
}

class _RechazarCitaSheetState extends State<_RechazarCitaSheet> {
  static const _otro = 'Otro motivo';
  static const _motivos = [
    'Profesional no disponible',
    'Negocio cerrado',
    'Emergencia',
    _otro,
  ];

  final _otroController = TextEditingController();
  String? _motivo;
  String? _error;

  @override
  void dispose() {
    _otroController.dispose();
    super.dispose();
  }

  void _rechazar() {
    final motivo = _motivo == _otro ? _otroController.text.trim() : _motivo;
    if (motivo == null || motivo.isEmpty) {
      setState(
        () => _error = _motivo == null
            ? 'Elige un motivo para continuar.'
            : 'Escribe el motivo.',
      );
      return;
    }
    Navigator.pop(context, motivo);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              '¿Por qué rechazas la cita de ${widget.cliente}?',
              style: text.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Guardaremos el motivo en la cita. No podrás deshacer el rechazo.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String>(
            groupValue: _motivo,
            onChanged: (v) => setState(() {
              _motivo = v;
              _error = null;
            }),
            child: Column(
              children: [
                for (final m in _motivos)
                  RadioListTile<String>(
                    value: m,
                    contentPadding: EdgeInsets.zero,
                    title: Text(m, style: text.bodyLarge),
                  ),
              ],
            ),
          ),
          if (_motivo == _otro)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: TextField(
                controller: _otroController,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Motivo',
                  errorText: _error,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
            )
          else if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: text.bodyMedium?.copyWith(color: AppColors.danger),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(label: 'Rechazar cita', onPressed: _rechazar),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Conservar cita'),
            ),
          ),
        ],
      ),
    );
  }
}
