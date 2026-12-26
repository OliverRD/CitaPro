import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/profile/avatar_usuario.dart';
import 'package:flutter_application_1/presentation/widgets/profile/fila_dato.dart';
import 'package:flutter_application_1/presentation/widgets/profile/formularios_perfil.dart';
import 'package:flutter_application_1/presentation/widgets/profile/hoja_formulario.dart';
import '../viewmodels/profile_viewmodel.dart';
import 'businessregistration_screen.dart';
import 'login_view.dart';

class ProfileScreen extends StatefulWidget {
  final bool isAdmin;
  const ProfileScreen({super.key, this.isAdmin = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _cerrando = false;

  Future<void> _cambiarFoto(ProfileViewModel vm) async {
    final picker = ImagePicker();
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (picker.supportsImageSource(ImageSource.camera))
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Tomar una foto'),
                  onTap: () => Navigator.pop(hoja, ImageSource.camera),
                ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Elegir de la galería'),
                onTap: () => Navigator.pop(hoja, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (origen == null) return;

    String? error;
    try {
      final imagen = await picker.pickImage(
        source: origen,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (imagen == null) return;
      error = await vm.subirFotoUsuario(await imagen.readAsBytes());
    } on PlatformException catch (e) {
      error = e.code.contains('access_denied')
          ? 'CitaPro no tiene permiso para usar la cámara o tus fotos. '
                'Actívalo en los ajustes del teléfono.'
          : 'No pudimos abrir la imagen. Prueba con otra.';
    } catch (_) {
      error = 'No pudimos abrir la imagen. Prueba con otra.';
    }
    if (!mounted) return;
    showAppSnack(context, error ?? 'Foto actualizada', error: error != null);
  }

  Future<void> _editar(Widget formulario, String confirmacion) async {
    final guardado = await abrirHojaFormulario(context, formulario);
    if (guardado && mounted) showAppSnack(context, confirmacion);
  }

  Future<void> _cerrarSesion(ProfileViewModel vm) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        scrollable: true,
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tendrás que volver a entrar para ver tus citas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;

    setState(() => _cerrando = true);
    final cerrada = await vm.signOut();
    if (!mounted) return;
    if (cerrada) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginView()),
        (_) => false,
      );
    } else {
      setState(() => _cerrando = false);
      showAppSnack(
        context,
        'No pudimos cerrar la sesión. Inténtalo de nuevo.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Perfil'),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: vm.loadUserData,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (vm.tieneDatos)
                ..._datos(vm)
              else if (vm.errorMessage.isNotEmpty)
                MessageState.error(
                  title: vm.errorMessage,
                  onRetry: vm.loadUserData,
                )
              else
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando perfil',
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              // Siempre disponible, aunque el perfil no cargue.
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                ),
                onPressed: _cerrando ? null : () => _cerrarSesion(vm),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: Text(_cerrando ? 'Cerrando sesión…' : 'Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _datos(ProfileViewModel vm) {
    final text = Theme.of(context).textTheme;
    return [
      if (vm.errorMessage.isNotEmpty) ...[
        AppCard(
          color: AppColors.warningSoft,
          child: Text(
            'No pudimos actualizar tu perfil. Desliza hacia abajo para volver '
            'a intentarlo.',
            style: text.bodyMedium?.copyWith(color: AppColors.warning),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      Row(
        children: [
          AvatarUsuario(nombre: vm.userName, foto: vm.userPhotoUrl, radio: 36),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    vm.userName.isEmpty ? 'Sin nombre' : vm.userName,
                    style: text.titleLarge,
                  ),
                ),
                if (widget.isAdmin)
                  Text(
                    'Administrador del negocio',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: vm.isSubiendoFoto ? null : () => _cambiarFoto(vm),
                  child: Text(
                    vm.isSubiendoFoto ? 'Subiendo foto…' : 'Cambiar foto',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      SectionTitle(
        'Tus datos',
        actionLabel: 'Editar',
        onAction: () => _editar(FormularioDatos(vm), 'Datos guardados'),
      ),
      AppCard(
        child: Column(
          children: [
            FilaDato(
              etiqueta: 'Correo',
              valor: vm.userEmail.isEmpty ? 'Sin registrar' : vm.userEmail,
            ),
            const Divider(),
            FilaDato(
              etiqueta: 'Teléfono',
              valor: vm.userPhone.isEmpty ? 'Sin registrar' : vm.userPhone,
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      const SectionTitle('Seguridad'),
      const SizedBox(height: AppSpacing.sm),
      if (vm.tieneContrasena)
        _enlace(
          icono: Icons.lock_outline_rounded,
          titulo: 'Cambiar contraseña',
          onTap: () =>
              _editar(FormularioContrasena(vm), 'Contraseña actualizada'),
        )
      else
        AppCard(
          child: Text(
            'Entras con Google. Tu contraseña se cambia en tu cuenta de Google.',
            style: text.bodyMedium,
          ),
        ),
      if (!widget.isAdmin) ...[
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('¿Tienes un negocio?'),
        const SizedBox(height: AppSpacing.sm),
        _enlace(
          icono: Icons.storefront_outlined,
          titulo: 'Registra tu negocio',
          detalle: 'Recibe y organiza tus citas en CitaPro.',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BusinessIntroView()),
          ),
        ),
      ],
    ];
  }

  Widget _enlace({
    required IconData icono,
    required String titulo,
    String? detalle,
    required VoidCallback onTap,
  }) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icono, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: text.titleSmall),
                if (detalle != null) Text(detalle, style: text.bodySmall),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
