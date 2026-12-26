import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/calendario_viewmodel.dart';
import '../viewmodels/citas_admin_viewmodel.dart';
import '../viewmodels/dashboard_viewmodel.dart';
import '../widgets/admin/admin_comunes.dart';
import 'admin_citas_screen.dart';
import 'calendario_screen.dart';
import 'clientes_screen.dart';
import 'dashboard_screen.dart';
import 'profile_screen.dart';

class AdminNavigationScreen extends StatefulWidget {
  const AdminNavigationScreen({super.key});

  @override
  State<AdminNavigationScreen> createState() => _AdminNavigationScreenState();
}

class _AdminNavigationScreenState extends State<AdminNavigationScreen> {
  static const _tabCitas = 1;

  // Compartidos por las pestañas: una cita confirmada en una se ve en todas.
  final _dashboard = DashboardViewModel();
  final _citas = CitasAdminViewModel();
  final _calendario = CalendarioViewModel();
  late final AppLifecycleListener _ciclo;

  int _currentIndex = 0;

  /// Cada pestaña se crea al visitarla por primera vez y luego se conserva.
  final Set<int> _visitadas = {0};
  int? _negocioCargado;

  @override
  void initState() {
    super.initState();
    _citas.onCambio = () {
      _dashboard.cargarDashboard();
      _calendario.refrescar();
    };
    _dashboard.addListener(_cargarCitasDelNegocio);
    _dashboard.cargarDashboard();
    _ciclo = AppLifecycleListener(onResume: _refrescar);
  }

  /// Las citas necesitan el id del negocio, que llega con el dashboard.
  void _cargarCitasDelNegocio() {
    final id = _dashboard.idNegocio;
    if (id == null || id == _negocioCargado) return;
    _negocioCargado = id;
    _citas.cargarCitas(id);
  }

  void _refrescar() {
    _dashboard.cargarDashboard();
    if (_negocioCargado case final id?) _citas.cargarCitas(id);
    _calendario.refrescar();
  }

  void _irA(int index) => setState(() {
    _currentIndex = index;
    _visitadas.add(index);
  });

  void _verCitas(String filtro) {
    _citas.cambiarFiltro(filtro);
    _irA(_tabCitas);
  }

  @override
  void dispose() {
    _ciclo.dispose();
    _dashboard.dispose();
    _citas.dispose();
    _calendario.dispose();
    super.dispose();
  }

  Widget _pantalla(int index) => switch (index) {
    0 => DashboardScreen(onVerCitas: _verCitas),
    1 => const AdminCitasScreen(),
    2 => const CalendarioScreen(),
    3 => NegocioRequerido(builder: (_, _) => const ClientesScreen()),
    _ => const ProfileScreen(isAdmin: true),
  };

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _dashboard),
        ChangeNotifierProvider.value(value: _citas),
        ChangeNotifierProvider.value(value: _calendario),
      ],
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            for (var i = 0; i < 5; i++)
              _visitadas.contains(i) ? _pantalla(i) : const SizedBox.shrink(),
          ],
        ),
        // La barra ya limita el texto a 1.3; con 1.2 «Clientes» cabe en 320 px.
        bottomNavigationBar: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: _irA,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Inicio',
              ),
              NavigationDestination(
                icon: _IconoCitas(Icons.event_note_outlined),
                selectedIcon: _IconoCitas(Icons.event_note_rounded),
                label: 'Citas',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month_rounded),
                label: 'Agenda',
              ),
              NavigationDestination(
                icon: Icon(Icons.people_outline_rounded),
                selectedIcon: Icon(Icons.people_rounded),
                label: 'Clientes',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Perfil',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icono de Citas con el número de solicitudes por responder.
class _IconoCitas extends StatelessWidget {
  final IconData icono;
  const _IconoCitas(this.icono);

  @override
  Widget build(BuildContext context) {
    final n = context.select(
      (CitasAdminViewModel vm) => vm.contar('pendiente'),
    );
    return Badge(
      isLabelVisible: n > 0,
      label: Text(n > 99 ? '99+' : '$n', semanticsLabel: '$n por responder'),
      child: Icon(icono),
    );
  }
}
