import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/data/models/booking_model.dart';
import 'package:flutter_application_1/presentation/widgets/app_widgets.dart';
import 'package:flutter_application_1/presentation/widgets/client/cita_card.dart';
import 'package:flutter_application_1/presentation/widgets/client/formato.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum _Periodo {
  todo('Todo'),
  mes('Últimos 30 días'),
  anio('Este año');

  final String etiqueta;

  const _Periodo(this.etiqueta);
}

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => HistoryViewState();
}

class HistoryViewState extends State<HistoryView> {
  final _supabase = Supabase.instance.client;

  List<Booking> _citas = [];
  _Periodo _periodo = _Periodo.todo;
  bool _isLoading = true;
  bool _error = false;
  int _carga = 0;
  final _ocultando = <int>{};

  @override
  void initState() {
    super.initState();
    recargar();
  }

  Future<void> recargar() async {
    final carga = ++_carga;
    setState(() {
      _isLoading = true;
      _error = false;
    });

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('No hay sesión activa');

      final usuario = await _supabase
          .from('usuarios')
          .select('id_usuario')
          .eq('auth_id', user.id)
          .single();

      // Con * la consulta funciona aunque la columna oculta_cliente (migración
      // 20261225230000) todavía no exista; las ocultas se filtran aquí.
      final res = await _supabase
          .from('citas')
          .select('''
            *,
            negocio:id_negocio ( nombre ),
            profesionales:id_profesional (
              usuarios:id_usuario ( nombreUser )
            ),
            detalle_cita (
              servicios:id_servicio ( id_servicio, nombre )
            )
          ''')
          .eq('id_userCliente', usuario['id_usuario'] as int)
          .order('fecha_cita', ascending: false)
          .order('hora', ascending: false);
      if (!mounted || carga != _carga) return;

      final hoy = fechaIso(ahoraEnRD());
      _citas = res
          .map(Booking.fromJson)
          .where((c) => !c.ocultaCliente && c.enHistorial(hoy))
          .toList();
    } catch (e) {
      if (!mounted || carga != _carga) return;
      _error = true;
      debugPrint('Error cargando historial: $e');
    }
    setState(() => _isLoading = false);
  }

  List<Booking> get _visibles {
    final ahora = ahoraEnRD();
    final desde = switch (_periodo) {
      _Periodo.todo => '',
      _Periodo.mes => fechaIso(ahora.subtract(const Duration(days: 30))),
      _Periodo.anio => '${ahora.year}-01-01',
    };
    return _citas.where((c) => c.date.compareTo(desde) >= 0).toList();
  }

  static double _gastado(List<Booking> citas) => citas
      .where((c) => c.status == 'completada')
      .fold(0, (suma, c) => suma + c.total);

  Future<void> _compartir(BuildContext boton) async {
    final citas = _visibles;
    final texto = StringBuffer()
      ..writeln('Mi historial de CitaPro')
      ..writeln('Periodo: ${_periodo.etiqueta}')
      ..writeln(
        'Gastado en citas completadas: ${formatoPrecio(_gastado(citas))}',
      );
    for (final c in citas) {
      texto
        ..writeln()
        ..writeln('${c.date}, ${formatoHora(c.time)}')
        ..writeln('${c.businessName}: ${c.serviceName}')
        ..writeln('${StatusChip.label(c.status)} · ${formatoPrecio(c.total)}');
    }

    // El iPad necesita saber desde dónde abrir el menú de compartir.
    final caja = boton.findRenderObject() as RenderBox;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: texto.toString(),
          subject: 'Mi historial de CitaPro',
          sharePositionOrigin: caja.localToGlobal(Offset.zero) & caja.size,
        ),
      );
    } catch (e) {
      debugPrint('Error compartiendo historial: $e');
      if (!mounted) return;
      showAppSnack(context, 'No pudimos compartir tu historial.', error: true);
    }
  }

  Future<void> _ocultar(Booking cita) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('¿Quitar esta cita de tu historial?'),
        content: Text(
          'Dejarás de ver tu cita en ${cita.businessName}. '
          'El negocio la conserva en sus registros.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Conservar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;

    setState(() => _ocultando.add(cita.idCita));
    String? error;
    try {
      await _supabase.rpc<void>(
        'ocultar_cita',
        params: {'p_id_cita': cita.idCita},
      );
    } on PostgrestException catch (e) {
      debugPrint('Error ocultando cita: $e');
      error = switch (e.code) {
        // La función aún no existe: falta ejecutar la migración.
        'PGRST202' || '42883' =>
          'Quitar citas todavía no está disponible. Tu historial no cambió.',
        final String c when c.startsWith('CP') => e.message,
        _ => 'No pudimos quitar la cita. Inténtalo de nuevo.',
      };
    } catch (e) {
      debugPrint('Error ocultando cita: $e');
      error = 'No pudimos quitar la cita. Revisa tu conexión.';
    }
    if (!mounted) return;
    setState(() {
      _ocultando.remove(cita.idCita);
      if (error == null) _citas.removeWhere((c) => c.idCita == cita.idCita);
    });
    showAppSnack(
      context,
      error ?? 'Quitaste la cita de tu historial.',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibles = _visibles;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Historial'),
        actions: [
          if (visibles.isNotEmpty)
            Builder(
              builder: (boton) => IconButton(
                tooltip: 'Compartir historial',
                icon: const Icon(Icons.share_outlined),
                onPressed: () => _compartir(boton),
              ),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: _isLoading && _citas.isEmpty
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Cargando tu historial',
              ),
            )
          : RefreshIndicator(
              onRefresh: recargar,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_error)
                    MessageState.error(
                      title: 'No pudimos cargar tu historial',
                      onRetry: recargar,
                    )
                  else if (_citas.isEmpty)
                    const MessageState(
                      icon: Icons.history_rounded,
                      title: 'Aún no tienes historial',
                      message: 'Aquí verás tus citas pasadas y canceladas.',
                    ),
                  if (_citas.isNotEmpty) ..._contenido(visibles),
                ],
              ),
            ),
    );
  }

  List<Widget> _contenido(List<Booking> visibles) {
    final text = Theme.of(context).textTheme;
    final completadas = visibles.where((c) => c.status == 'completada').length;
    return [
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final p in _Periodo.values)
            ChoiceChip(
              label: Text(p.etiqueta),
              selected: _periodo == p,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (_) => setState(() => _periodo = p),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      Text('Gastado en citas completadas', style: text.bodyMedium),
      Text(formatoPrecio(_gastado(visibles)), style: text.headlineMedium),
      Text(
        completadas == 1
            ? '1 cita completada'
            : '$completadas citas completadas',
        style: text.bodySmall,
      ),
      const SizedBox(height: AppSpacing.lg),
      if (visibles.isEmpty)
        MessageState(
          icon: Icons.event_busy_outlined,
          title: 'No hay citas en este periodo',
          actionLabel: 'Ver todo',
          onAction: () => setState(() => _periodo = _Periodo.todo),
        ),
      for (final cita in visibles)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: CitaCard(
            cita: cita,
            accion: IconButton(
              tooltip: 'Quitar del historial',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _ocultando.contains(cita.idCita)
                  ? null
                  : () => _ocultar(cita),
            ),
          ),
        ),
    ];
  }
}
