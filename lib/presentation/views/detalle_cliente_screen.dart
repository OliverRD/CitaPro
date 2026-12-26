import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/cliente_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/clientes_viewmodel.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/profile/avatar_usuario.dart';
import 'package:flutter_application_1/presentation/widgets/profile/cliente_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/profile/fila_dato.dart';
import 'package:flutter_application_1/presentation/widgets/profile/formularios_perfil.dart';
import 'package:flutter_application_1/presentation/widgets/profile/hoja_formulario.dart';

class DetalleClienteScreen extends StatelessWidget {
  final int idNegocio;
  const DetalleClienteScreen({super.key, required this.idNegocio});

  Future<void> _editarFicha(BuildContext context, ClientesViewModel vm) async {
    final guardado = await abrirHojaFormulario(
      context,
      FormularioNotasCliente(vm, idNegocio: idNegocio),
    );
    if (guardado && context.mounted) showAppSnack(context, 'Ficha guardada');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ClientesViewModel>();
    final cliente = vm.clienteSeleccionado;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Cliente'),
      ),
      body: SafeArea(
        top: false,
        child: cliente != null
            ? RefreshIndicator(
                onRefresh: () => vm.recargarDetalle(idNegocio),
                child: _contenido(context, vm, cliente),
              )
            : vm.errorDetalle != null
            ? SingleChildScrollView(
                child: MessageState.error(
                  title: vm.errorDetalle!,
                  onRetry: () => vm.recargarDetalle(idNegocio),
                ),
              )
            : const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando cliente',
                ),
              ),
      ),
    );
  }

  Widget _contenido(
    BuildContext context,
    ClientesViewModel vm,
    ClienteEntity cliente,
  ) {
    final text = Theme.of(context).textTheme;
    final primera = cliente.primeraVisita;
    final ultima = cliente.ultimaVisita;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (vm.errorDetalle != null) ...[
          AppCard(
            color: AppColors.warningSoft,
            child: Text(
              'No pudimos actualizar estos datos. Desliza hacia abajo para '
              'volver a intentarlo.',
              style: text.bodyMedium?.copyWith(color: AppColors.warning),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: [
            AvatarUsuario(
              nombre: cliente.nombre,
              foto: cliente.foto,
              radio: 32,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(cliente.nombre, style: text.titleLarge),
                  ),
                  if (cliente.etiqueta.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    EtiquetaCliente(cliente.etiqueta),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        TarjetaAlergias(cliente.alergias),
        const SizedBox(height: AppSpacing.md),
        SectionTitle(
          'Ficha',
          actionLabel: 'Editar',
          onAction: () => _editarFicha(context, vm),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FilaDato(
                etiqueta: 'Preferencias',
                valor: cliente.preferencias ?? 'Sin registrar',
              ),
              const Divider(),
              FilaDato(
                etiqueta: 'Observaciones',
                valor: cliente.observaciones ?? 'Sin registrar',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Contacto'),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            children: [
              FilaDato(
                etiqueta: 'Teléfono',
                valor: cliente.telefono.isEmpty
                    ? 'Sin registrar'
                    : cliente.telefono,
                copiable: cliente.telefono.isNotEmpty,
              ),
              const Divider(),
              FilaDato(
                etiqueta: 'Correo',
                valor: cliente.correo.isEmpty
                    ? 'Sin registrar'
                    : cliente.correo,
                copiable: cliente.correo.isNotEmpty,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Historial'),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            children: [
              FilaDato(
                etiqueta: 'Última visita',
                valor: ultima == null
                    ? 'Aún sin visitas'
                    : formatoFecha(ultima),
              ),
              if (primera != null) ...[
                const Divider(),
                FilaDato(
                  etiqueta: 'Primera visita',
                  valor: formatoFecha(primera),
                ),
              ],
              const Divider(),
              FilaDato(
                etiqueta: 'Visitas',
                valor:
                    '${cliente.totalVisitas} de ${cliente.totalCitas} '
                    '${cliente.totalCitas == 1 ? 'cita' : 'citas'}',
              ),
              const Divider(),
              FilaDato(
                etiqueta: 'Total en servicios',
                valor: formatoPrecio(cliente.totalInvertido),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const SectionTitle('Servicios recibidos'),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cliente.serviciosRecibidos.isEmpty)
                Text(
                  'Todavía ninguno',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                )
              else
                for (final servicio in cliente.serviciosRecibidos)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Text(servicio, style: text.bodyLarge),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
