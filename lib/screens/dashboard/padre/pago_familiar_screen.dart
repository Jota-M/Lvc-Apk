import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/mensualidad.dart';
import '../../../providers/mensualidades_provider.dart';
import '../../../widgets/mensualidad_seleccionable_card.dart';
import 'qr_pago_familiar_screen.dart';

/// Selección de mensualidades de varios hijos para pagar juntas en un
/// solo QR. Mismo patrón que el modo "Pago familiar" de la web: el
/// padre elige a mano (sin preselección) qué mensualidades de cada
/// hijo entran, mínimo 2 en total.
class PagoFamiliarScreen extends HookConsumerWidget {
  const PagoFamiliarScreen({super.key, required this.hijos});

  final List<Hijo> hijos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seleccionadas = useState<Set<int>>({});

    final mensualidadesPorHijo = <Hijo, AsyncValue<List<Mensualidad>>>{
      for (final h in hijos) h: ref.watch(mensualidadesProvider(h.estudianteId)),
    };

    final cargando = mensualidadesPorHijo.values.any((v) => v.isLoading);
    final conError = mensualidadesPorHijo.values.any((v) => v.hasError);

    // Mapa id -> mensualidad, de todos los hijos, para calcular el total.
    final todasPagables = <Mensualidad>[];
    for (final v in mensualidadesPorHijo.values) {
      v.whenData((lista) {
        todasPagables.addAll(lista.where((m) => m.estado == 'vencido' || m.estado == 'pendiente'));
      });
    }

    void toggle(int id) {
      final next = {...seleccionadas.value};
      next.contains(id) ? next.remove(id) : next.add(id);
      seleccionadas.value = next;
    }

    final mensSeleccionadas = todasPagables.where((m) => seleccionadas.value.contains(m.mensualidadId)).toList();
    final totalSeleccionado = mensSeleccionadas.fold<double>(0, (s, m) => s + m.montoFinal);
    final hijosInvolucrados = mensualidadesPorHijo.values.where((v) {
      return v.maybeWhen(
        data: (lista) => lista.any((m) => seleccionadas.value.contains(m.mensualidadId)),
        orElse: () => false,
      );
    }).length;

    Future<void> pagar() async {
      final ids = mensSeleccionadas.map((m) => m.mensualidadId).toList();
      final pagado = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => QrPagoFamiliarScreen(mensualidadIds: ids)),
      );
      if (pagado == true) {
        seleccionadas.value = {};
        for (final h in hijos) {
          ref.invalidate(mensualidadesProvider(h.estudianteId));
        }
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pago familiar')),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : conError
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No pudimos cargar las mensualidades de tus hijos.', textAlign: TextAlign.center),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Text(
                        'Elegí mensualidades de uno o varios hijos y pagalas juntas en un solo QR.',
                        style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65)),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 20),
                        children: [
                          for (final entry in mensualidadesPorHijo.entries)
                            entry.value.maybeWhen(
                              data: (lista) {
                                final pagables = lista
                                    .where((m) => m.estado == 'vencido' || m.estado == 'pendiente')
                                    .toList()
                                  ..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));
                                return _HijoSeccion(
                                  hijo: entry.key,
                                  pagables: pagables,
                                  seleccionadas: seleccionadas.value,
                                  onToggle: toggle,
                                );
                              },
                              orElse: () => const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                    _BarraPagoFamiliar(
                      cantidad: mensSeleccionadas.length,
                      hijosInvolucrados: hijosInvolucrados,
                      total: totalSeleccionado,
                      onPagar: mensSeleccionadas.length >= 2 ? pagar : null,
                    ),
                  ],
                ),
    );
  }
}

class _HijoSeccion extends StatelessWidget {
  const _HijoSeccion({
    required this.hijo,
    required this.pagables,
    required this.seleccionadas,
    required this.onToggle,
  });

  final Hijo hijo;
  final List<Mensualidad> pagables;
  final Set<int> seleccionadas;
  final void Function(int id) onToggle;

  @override
  Widget build(BuildContext context) {
    final seleccionadasDeEsteHijo = pagables.where((m) => seleccionadas.contains(m.mensualidadId)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Row(
            children: [
              Icon(Icons.person_outline, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hijo.nombreCompleto,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
              ),
              if (seleccionadasDeEsteHijo > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$seleccionadasDeEsteHijo seleccionada${seleccionadasDeEsteHijo == 1 ? '' : 's'}',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary),
                  ),
                ),
            ],
          ),
        ),
        if (pagables.isEmpty)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Sin mensualidades pendientes.', style: TextStyle(fontSize: 12.5, color: Colors.grey)),
          )
        else
          ...pagables.map((m) => MensualidadSeleccionableCard(
                mensualidad: m,
                seleccionada: seleccionadas.contains(m.mensualidadId),
                onToggle: () => onToggle(m.mensualidadId),
              )),
      ],
    );
  }
}

class _BarraPagoFamiliar extends StatelessWidget {
  const _BarraPagoFamiliar({
    required this.cantidad,
    required this.hijosInvolucrados,
    required this.total,
    required this.onPagar,
  });

  final int cantidad;
  final int hijosInvolucrados;
  final double total;
  final VoidCallback? onPagar;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPagar != null;
    final etiqueta = cantidad == 0
        ? 'Seleccioná al menos 2 mensualidades'
        : cantidad == 1
            ? 'Seleccioná 1 mensualidad más'
            : 'Pagar $cantidad mensualidades${hijosInvolucrados > 1 ? ' · $hijosInvolucrados hijos' : ''} — Bs ${total.toStringAsFixed(2)}';

    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, -3)),
          ],
        ),
        child: FilledButton(
          onPressed: onPagar,
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
          child: Text(
            etiqueta,
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: habilitado ? 14 : 12.5),
          ),
        ),
      ),
    );
  }
}
