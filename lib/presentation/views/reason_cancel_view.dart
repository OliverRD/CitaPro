import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/viewmodels/booking_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/client/aviso.dart';
import 'package:provider/provider.dart';

/// Confirma la cancelación de una cita y recoge el motivo.
class ReasonCancelView extends StatefulWidget {
  final String businessName;
  final int idCita;

  /// Fecha y hora de la cita, para que se sepa cuál se cancela.
  final String? fechaHora;

  const ReasonCancelView({
    super.key,
    required this.businessName,
    required this.idCita,
    this.fechaHora,
  });

  @override
  State<ReasonCancelView> createState() => _ReasonCancelViewState();
}

class _ReasonCancelViewState extends State<ReasonCancelView> {
  static const _otro = 'Otro motivo';
  static const _motivos = [
    'Cambio de planes u horario',
    'Emergencia personal o médica',
    'Clima o transporte',
    'Encontré otra opción',
    'Me equivoqué al reservar',
    _otro,
  ];

  final _otroController = TextEditingController();
  String? _motivo;
  String? _error;
  String? _errorOtro;

  @override
  void dispose() {
    _otroController.dispose();
    super.dispose();
  }

  Future<void> _cancelar() async {
    final motivo = _motivo == _otro ? _otroController.text.trim() : _motivo;
    setState(() {
      _error = motivo == null ? 'Elige un motivo para cancelar.' : null;
      _errorOtro = motivo == '' ? 'Escribe el motivo.' : null;
    });
    if (motivo == null || motivo.isEmpty) return;

    final vm = context.read<BookingViewModel>();
    final cancelada = await vm.cancelarCitaConMotivo(widget.idCita, motivo);
    if (!mounted) return;
    if (cancelada) {
      showAppSnack(context, 'Cancelaste tu cita en ${widget.businessName}.');
      Navigator.pop(context);
    } else {
      setState(() => _error = vm.errorCancelacion);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final enviando = context.select<BookingViewModel, bool>(
      (vm) => vm.isCancelando,
    );
    final fechaHora = widget.fechaHora;

    return PopScope(
      canPop: !enviando,
      child: Scaffold(
        appBar: AppBar(title: const Text('Cancelar cita')),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: enviando,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text('¿Por qué cancelas?', style: text.headlineSmall),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Tu cita en ${widget.businessName}'
                  '${fechaHora == null ? '' : ' ($fechaHora)'} se cancelará '
                  'y el horario quedará libre. No podrás deshacerlo.',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: RadioGroup<String>(
                    groupValue: _motivo,
                    onChanged: (m) => setState(() {
                      _motivo = m;
                      _error = null;
                    }),
                    child: Column(
                      children: [
                        for (final (i, m) in _motivos.indexed) ...[
                          if (i > 0) const Divider(),
                          RadioListTile<String>(value: m, title: Text(m)),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_motivo == _otro) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _otroController,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: 'Escribe el motivo',
                      errorText: _errorOtro,
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Aviso(_error!, tipo: TipoAviso.error),
                ],
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Cancelar cita',
                  loading: enviando,
                  onPressed: _cancelar,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: const Text('Conservar cita'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
