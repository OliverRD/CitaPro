import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';

/// Etiqueta y valor. Con [copiable] añade un botón para copiar el valor.
class FilaDato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final bool copiable;

  const FilaDato({
    super.key,
    required this.etiqueta,
    required this.valor,
    this.copiable = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(etiqueta, style: text.bodySmall),
                  Text(valor, style: text.bodyLarge),
                ],
              ),
            ),
          ),
        ),
        if (copiable)
          IconButton(
            tooltip: 'Copiar ${etiqueta.toLowerCase()}',
            icon: const Icon(Icons.copy_rounded, size: 20),
            color: AppColors.textSecondary,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: valor));
              if (context.mounted) showAppSnack(context, '$etiqueta copiado');
            },
          ),
      ],
    );
  }
}
