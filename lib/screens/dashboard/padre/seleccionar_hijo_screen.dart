import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../providers/hijos_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';

/// Paso intermedio visual para elegir a qué hijo entrar en un módulo
/// (Asistencia, Notas, Tareas, Seguimiento...). Se adapta automáticamente
/// a modo claro (celeste) y modo oscuro (ámbar sobre obsidiana).
class SeleccionarHijoScreen extends ConsumerWidget {
  const SeleccionarHijoScreen({
    super.key,
    required this.titulo,
    required this.destino,
    this.subtitulo,
  });

  final String titulo;
  final Widget Function(Hijo hijo) destino;
  final String? subtitulo;

  String _subtituloModulo() {
    if (subtitulo != null && subtitulo!.trim().isNotEmpty) {
      return subtitulo!.trim();
    }
    switch (titulo.trim().toLowerCase()) {
      case 'asistencia':
        return 'Elige a tu hijo para consultar su asistencia.';
      case 'notas':
        return 'Elige a tu hijo para consultar sus notas.';
      case 'tareas':
        return 'Elige a tu hijo para consultar sus tareas.';
      case 'seguimiento':
        return 'Elige a tu hijo para consultar su seguimiento.';
      default:
        return 'Elige a tu hijo para consultar ${titulo.toLowerCase()}.';
    }
  }

  (IconData, IconData) _iconosModulo() {
    switch (titulo.trim().toLowerCase()) {
      case 'asistencia':
        return (Icons.event_available_rounded, Icons.calendar_month_rounded);
      case 'notas':
        return (Icons.workspace_premium_rounded, Icons.menu_book_rounded);
      case 'tareas':
        return (Icons.task_alt_rounded, Icons.assignment_rounded);
      case 'seguimiento':
        return (Icons.insights_rounded, Icons.menu_book_rounded);
      default:
        return (Icons.school_rounded, Icons.menu_book_rounded);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final hijosAsync = ref.watch(hijosProvider);
    final iconos = _iconosModulo();

    return SelectorHijosLayout(
      tituloHeader: 'Seleccionar hijo',
      subtitulo: _subtituloModulo(),
      emblemTopIcon: iconos.$1,
      emblemBaseIcon: iconos.$2,
      child: hijosAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
        error: (_, _) => SelectorHijosStateCard(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No pudimos cargar a tus hijos.',
          onRetry: () => ref.invalidate(hijosProvider),
        ),
        data: (hijos) {
          if (hijos.isEmpty) {
            return const SelectorHijosStateCard(
              icon: Icons.person_search_rounded,
              mensaje: 'No tenés hijos vinculados todavía.',
            );
          }

          return SelectorHijosListBody(
            seccionTitulo: 'Mis hijos',
            contadorLabel: '${hijos.length} hijo${hijos.length == 1 ? '' : 's'}',
            onRefresh: () async => ref.invalidate(hijosProvider),
            cards: [
              for (final hijo in hijos)
                HijoSelectorItemCard(
                  nombre: hijo.nombreCompleto,
                  fotoUrl: hijo.fotoUrl,
                  inicial: hijo.nombres,
                  subtituloPill: [hijo.grado, hijo.paralelo]
                      .where((e) => e != null && e.trim().isNotEmpty)
                      .join(' - '),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => destino(hijo)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
