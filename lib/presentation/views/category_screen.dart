import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/domain/usecases/categoria_entity.dart';
import 'package:flutter_application_1/presentation/viewmodels/categoria_viewmodel.dart';
import 'package:flutter_application_1/presentation/views/business_form_screen.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/auth/auth_widgets.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  late final CategoriaViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = CategoriaViewModel()..loadCategorias();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _continuar() {
    final categoria = _viewModel.selectedCategoria;
    if (categoria == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BusinessFormScreen(idCategoria: categoria.idCategoria),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Scaffold(
        appBar: AppBar(title: const Text('Tu negocio')),
        body: Consumer<CategoriaViewModel>(
          builder: (context, vm, _) => FormPage(
            children: [
              const StepProgress(1),
              const SizedBox(height: AppSpacing.lg),
              const PageHeading(
                title: '¿Qué tipo de negocio tienes?',
                subtitle: 'Elige la categoría que mejor lo describe.',
              ),
              const SizedBox(height: AppSpacing.lg),
              ..._contenido(vm),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _contenido(CategoriaViewModel vm) {
    if (vm.isLoading) {
      return const [
        Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Cargando categorías',
            ),
          ),
        ),
      ];
    }
    if (vm.error != null) {
      return [MessageState.error(title: vm.error!, onRetry: vm.loadCategorias)];
    }
    if (vm.categorias.isEmpty) {
      return [
        MessageState(
          icon: Icons.category_outlined,
          title: 'Aún no hay categorías',
          message: 'Vuelve a intentarlo en un momento.',
          actionLabel: 'Actualizar',
          onAction: vm.loadCategorias,
        ),
      ];
    }

    final elegida = vm.selectedCategoria;
    return [
      for (final categoria in vm.categorias)
        _OpcionCategoria(
          categoria: categoria,
          selected: elegida?.idCategoria == categoria.idCategoria,
          onTap: () => vm.selectCategoria(categoria),
        ),
      const SizedBox(height: AppSpacing.md),
      PrimaryButton(
        label: elegida == null ? 'Elige una categoría' : 'Continuar',
        onPressed: elegida == null ? null : _continuar,
      ),
    ];
  }
}

class _OpcionCategoria extends StatelessWidget {
  final CategoriaEntity categoria;
  final bool selected;
  final VoidCallback onTap;

  const _OpcionCategoria({
    required this.categoria,
    required this.selected,
    required this.onTap,
  });

  static IconData _icono(String nombre) {
    final texto = nombre.toLowerCase();
    if (texto.contains('barber')) return Icons.content_cut_rounded;
    if (texto.contains('belleza') || texto.contains('spa')) {
      return Icons.spa_outlined;
    }
    if (texto.contains('salud')) return Icons.health_and_safety_outlined;
    if (texto.contains('fitness')) return Icons.fitness_center_rounded;
    return Icons.storefront_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final descripcion = categoria.descripcionCateg.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: MergeSemantics(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: selected,
          child: Card(
            color: selected ? AppColors.primarySoft : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.border,
                // Ancho fijo para que el contenido no salte al elegir.
                width: 2,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    IconBadge(_icono(categoria.nombreCateg)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(categoria.nombreCateg, style: text.titleSmall),
                          if (descripcion.isNotEmpty)
                            Text(
                              descripcion,
                              style: text.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? AppColors.primary : AppColors.outline,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
