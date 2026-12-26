import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/booking_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';
import 'bookings_view.dart';
import 'history_view.dart';
import 'home_view.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  static const inicio = 0;
  static const citas = 1;
  static const historial = 2;

  /// Pestaña con la que se abre.
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = inicio});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex = widget.initialIndex;
  final _historialKey = GlobalKey<HistoryViewState>();

  late final List<Widget> _screens = [
    const HomeView(),
    BookingsView(onExplorar: () => _irA(MainNavigationScreen.inicio)),
    HistoryView(key: _historialKey),
    ChangeNotifierProvider(
      create: (_) => ProfileViewModel(),
      child: const ProfileScreen(),
    ),
  ];

  void _irA(int index) {
    // Las pestañas siguen vivas al cambiar: se actualizan al volver a ellas,
    // porque el negocio puede haber confirmado o rechazado una cita.
    if (index == MainNavigationScreen.citas) {
      context.read<BookingViewModel>().cargarMisCitas();
    } else if (index == MainNavigationScreen.historial) {
      _historialKey.currentState?.recargar();
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _irA,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Mis citas',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'Historial',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
