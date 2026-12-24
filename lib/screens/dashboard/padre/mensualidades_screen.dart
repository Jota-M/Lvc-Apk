import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../providers/mensualidades_provider.dart';
import '../../../widgets/estado_pagos_header.dart';
import '../../../widgets/mensualidad_seleccionable_card.dart';
import '../../../widgets/mensualidad_card.dart';
import 'historial_pagos_screen.dart';
import 'qr_pago_screen.dart';
import 'qr_pago_multiple_screen.dart';

/// Estado de pagos de un hijo. Muestra las mensualidades vencidas y
/// pendientes como una lista seleccionable — por defecto vienen
/// marcadas las vencidas, pero el padre puede destildar la que no le
/// alcance ese mes y pagar solo el resto en un mismo QR. El historial
/// de mensualidades ya pagadas queda aparte, de solo lectura.
class MensualidadesScreen extends HookConsumerWidget {
  const MensualidadesScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mensualidadesAsync = ref.watch(mensualidadesProvider(hijo.estudianteId));
    final seleccionadas = useState<Set<int>>({});
    final yaPreseleccionado = useRef(false);

    void abrirHistorial() {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HistorialPagosScreen(hijo: hijo)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(hijo.nombreCompleto),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Historial y facturas',
            onPressed: abrirHistorial,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mensualidadesProvider(hijo.estudianteId).future),
        child: mensualidadesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            onRetry: () => ref.invalidate(mensualidadesProvider(hijo.estudianteId)),
          ),
          data: (mensualidades) {
            if (mensualidades.isEmpty) {
              return const _EmptyState();
            }

            // Mensualidades que se pueden pagar: vencidas + pendientes futuras.
            final pagables = mensualidades
                .where((m) => m.estado == 'vencido' || m.estado == 'pendiente')
                .toList()
              ..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));
            final vencidas = pagables.where((m) => m.estado == 'vencido').toList();
            final pagadas = mensualidades.where((m) => m.estado == 'pagado').toList();

            // Preselección: solo la primera vez que cargan los datos,
            // vienen marcadas las vencidas (no las pendientes futuras,
            // así el padre elige si quiere adelantarlas o no).
            if (!yaPreseleccionado.value && pagables.isNotEmpty) {
              yaPreseleccionado.value = true;
              Future.microtask(() {
                seleccionadas.value = vencidas.map((m) => m.mensualidadId).toSet();
              });
            }

            final idsPagables = pagables.map((m) => m.mensualidadId).toSet();
            final todasSeleccionadas = idsPagables.isNotEmpty &&
                idsPagables.every((id) => seleccionadas.value.contains(id));
            final mensSeleccionadas =
                pagables.where((m) => seleccionadas.value.contains(m.mensualidadId)).toList();
            final totalSeleccionado = mensSeleccionadas.fold<double>(0, (s, m) => s + m.montoFinal);
            final soloVencidasSeleccionadas =
                mensSeleccionadas.isNotEmpty && mensSeleccionadas.every((m) => m.estado == 'vencido');

            void toggle(int id) {
              final next = {...seleccionadas.value};
              next.contains(id) ? next.remove(id) : next.add(id);
              seleccionadas.value = next;
            }

            void toggleTodas() {
              seleccionadas.value = todasSeleccionadas ? {} : idsPagables;
            }

            Future<void> pagarSeleccionadas() async {
              final ids = mensSeleccionadas.map((m) => m.mensualidadId).toList();
              bool? pagado;
              if (ids.length == 1) {
                pagado = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => QrPagoScreen(mensualidadId: ids.first)),
                );
              } else {
                pagado = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => QrPagoMultipleScreen(
                      estudianteId: hijo.estudianteId,
                      mensualidadIds: ids,
                    ),
                  ),
                );
              }
              if (pagado == true) {
                seleccionadas.value = {};
                yaPreseleccionado.value = false;
                ref.invalidate(mensualidadesProvider(hijo.estudianteId));
              }
            }

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 20),
                    children: [
                      EstadoPagosHeader(mensualidades: mensualidades),
                      if (pagables.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Mensualidades vencidas',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(width: 6),
                                  CircleAvatar(
                                    radius: 9,
                                    backgroundColor: Colors.redAccent,
                                    child: Text(
                                      '${pagables.length}',
                                      style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: toggleTodas,
                                child: Text(
                                  todasSeleccionadas ? 'Deseleccionar todas' : 'Seleccionar todas',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...pagables.map((m) => MensualidadSeleccionableCard(
                              mensualidad: m,
                              seleccionada: seleccionadas.value.contains(m.mensualidadId),
                              onToggle: () => toggle(m.mensualidadId),
                            )),
                      ],
                      if (pagadas.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Pagadas (${pagadas.length})',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              GestureDetector(
                                onTap: abrirHistorial,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Historial y facturas',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...pagadas.map((m) => MensualidadCard(
                              mensualidad: m,
                              onTap: abrirHistorial,
                            )),
                      ],
                    ],
                  ),
                ),
                if (pagables.isNotEmpty)
                  _BarraPago(
                    cantidad: mensSeleccionadas.length,
                    total: totalSeleccionado,
                    soloVencidas: soloVencidasSeleccionadas,
                    onPagar: mensSeleccionadas.isEmpty ? null : pagarSeleccionadas,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BarraPago extends StatelessWidget {
  const _BarraPago({
    required this.cantidad,
    required this.total,
    required this.soloVencidas,
    required this.onPagar,
  });

  final int cantidad;
  final double total;
  final bool soloVencidas;
  final VoidCallback? onPagar;

  @override
  Widget build(BuildContext context) {
    final habilitado = onPagar != null;
    final etiqueta = cantidad == 0
        ? 'Seleccioná mensualidades para pagar'
        : soloVencidas
            ? 'Pagar $cantidad ${cantidad == 1 ? 'vencida' : 'vencidas'} — Bs ${total.toStringAsFixed(2)}'
            : 'Pagar $cantidad ${cantidad == 1 ? 'mensualidad' : 'mensualidades'} — Bs ${total.toStringAsFixed(2)}';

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
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            backgroundColor: habilitado ? (soloVencidas ? Colors.redAccent : null) : null,
          ),
          child: Text(etiqueta, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Este estudiante no tiene mensualidades registradas.', textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  const Text('No pudimos cargar las mensualidades.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
