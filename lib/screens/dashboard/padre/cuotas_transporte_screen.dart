import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo_transporte.dart';
import '../../../providers/transporte_provider.dart';
import '../../../widgets/estado_cuotas_transporte_header.dart';
import '../../../widgets/cuota_transporte_seleccionable_card.dart';
import '../../../widgets/cuota_transporte_card.dart';
import 'qr_pago_transporte_screen.dart';
import 'qr_pago_transporte_familiar_screen.dart';

/// Cuotas de transporte de un hijo — mismo patrón que MensualidadesScreen:
/// vencidas preseleccionadas, el padre puede ajustar la selección y
/// pagar todo junto en un solo QR. A diferencia de mensualidad, acá no
/// hay distinción entre "QR múltiple" y "QR familiar": el backend de
/// transporte tiene un único endpoint para 2+ cuotas (sea del mismo
/// hijo o de varios), así que siempre se usa QrPagoTransporteFamiliarScreen.
class CuotasTransporteScreen extends HookConsumerWidget {
  const CuotasTransporteScreen({super.key, required this.hijo});

  final HijoTransporte hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cuotasAsync = ref.watch(cuotasTransporteProvider(hijo.estudianteId));
    final seleccionadas = useState<Set<int>>({});
    final yaPreseleccionado = useRef(false);

    return Scaffold(
      appBar: AppBar(title: Text(hijo.nombreCompleto)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(cuotasTransporteProvider(hijo.estudianteId).future),
        child: cuotasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            onRetry: () => ref.invalidate(cuotasTransporteProvider(hijo.estudianteId)),
          ),
          data: (cuotas) {
            if (cuotas.isEmpty) {
              return const _EmptyState();
            }

            final pagables = cuotas
                .where((c) => c.estado == 'vencido' || c.estado == 'pendiente')
                .toList()
              ..sort((a, b) => a.fechaVencimiento.compareTo(b.fechaVencimiento));
            final vencidas = pagables.where((c) => c.estado == 'vencido').toList();
            final pagadas = cuotas
                .where((c) => c.estado == 'pagado' || c.estado == 'pagado_parcial')
                .toList();

            if (!yaPreseleccionado.value && pagables.isNotEmpty) {
              yaPreseleccionado.value = true;
              Future.microtask(() {
                seleccionadas.value = vencidas.map((c) => c.pagoId).toSet();
              });
            }

            final idsPagables = pagables.map((c) => c.pagoId).toSet();
            final todasSeleccionadas = idsPagables.isNotEmpty &&
                idsPagables.every((id) => seleccionadas.value.contains(id));
            final cuotasSeleccionadas =
            pagables.where((c) => seleccionadas.value.contains(c.pagoId)).toList();
            final totalSeleccionado = cuotasSeleccionadas.fold<double>(0, (s, c) => s + c.montoFinal);
            final soloVencidasSeleccionadas = cuotasSeleccionadas.isNotEmpty &&
                cuotasSeleccionadas.every((c) => c.estado == 'vencido');

            void toggle(int id) {
              final next = {...seleccionadas.value};
              next.contains(id) ? next.remove(id) : next.add(id);
              seleccionadas.value = next;
            }

            void toggleTodas() {
              seleccionadas.value = todasSeleccionadas ? {} : idsPagables;
            }

            Future<void> pagarSeleccionadas() async {
              final ids = cuotasSeleccionadas.map((c) => c.pagoId).toList();
              bool? pagado;
              if (ids.length == 1) {
                pagado = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => QrPagoTransporteScreen(pagoId: ids.first)),
                );
              } else {
                pagado = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => QrPagoTransporteFamiliarScreen(cuotaIds: ids),
                  ),
                );
              }
              if (pagado == true) {
                seleccionadas.value = {};
                yaPreseleccionado.value = false;
                ref.invalidate(cuotasTransporteProvider(hijo.estudianteId));
              }
            }

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 20),
                    children: [
                      EstadoCuotasTransporteHeader(cuotas: cuotas),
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
                                    'Cuotas pendientes',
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
                        ...pagables.asMap().entries.map((entry) => CuotaTransporteSeleccionableCard(
                          cuota: entry.value,
                          indice: entry.key + 1,
                          seleccionada: seleccionadas.value.contains(entry.value.pagoId),
                          onToggle: () => toggle(entry.value.pagoId),
                        )),
                      ],
                      if (pagadas.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                          child: Text(
                            'Pagadas',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        ...pagadas.map((c) => CuotaTransporteCard(cuota: c)),
                      ],
                    ],
                  ),
                ),
                if (pagables.isNotEmpty)
                  _BarraPago(
                    cantidad: cuotasSeleccionadas.length,
                    total: totalSeleccionado,
                    soloVencidas: soloVencidasSeleccionadas,
                    onPagar: cuotasSeleccionadas.isEmpty ? null : pagarSeleccionadas,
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
        ? 'Seleccioná cuotas para pagar'
        : soloVencidas
        ? 'Pagar $cantidad ${cantidad == 1 ? 'vencida' : 'vencidas'} — Bs ${total.toStringAsFixed(2)}'
        : 'Pagar $cantidad ${cantidad == 1 ? 'cuota' : 'cuotas'} — Bs ${total.toStringAsFixed(2)}';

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
              child: Text('Este estudiante no tiene cuotas de transporte registradas.', textAlign: TextAlign.center),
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
                  const Text('No pudimos cargar las cuotas de transporte.', textAlign: TextAlign.center),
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