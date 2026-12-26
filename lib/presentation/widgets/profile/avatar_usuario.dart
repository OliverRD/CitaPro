import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';

/// Foto de una persona. Muestra su inicial si no hay foto o no se puede cargar.
class AvatarUsuario extends StatelessWidget {
  final String nombre;
  final String? foto;
  final double radio;

  const AvatarUsuario({
    super.key,
    required this.nombre,
    this.foto,
    this.radio = 24,
  });

  @override
  Widget build(BuildContext context) {
    final url = foto;
    final text = Theme.of(context).textTheme;
    final inicial = nombre.trim().characters.firstOrNull?.toUpperCase();

    // Decorativo: el nombre siempre aparece al lado.
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radio,
        backgroundColor: AppColors.primarySoft,
        foregroundImage: url == null ? null : NetworkImage(url),
        onForegroundImageError: url == null ? null : (_, _) {},
        child: inicial == null
            ? Icon(
                Icons.person_outline_rounded,
                size: radio,
                color: AppColors.primaryDark,
              )
            : Text(
                inicial,
                textScaler: TextScaler.noScaling,
                style: (radio > 30 ? text.headlineSmall : text.titleMedium)
                    ?.copyWith(color: AppColors.primaryDark),
              ),
      ),
    );
  }
}
