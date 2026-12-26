import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo_transporte.dart';
import '../../../providers/transporte_provider.dart';
import '../../../widgets/cuota_transporte_card.dart';
import '../../../widgets/cuota_transporte_seleccionable_card.dart';
import '../../../widgets/estado_cuotas_transporte_header.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'qr_pago_transporte_familiar_screen.dart';
import 'qr_pago_transporte_screen.dart';

/// Cuotas de transporte de un hijo con selección múltiple y pago QR unificado.
class CuotasTransporteScreen extends HookConsumerWidget {
  const CuotasTransporteScreen({super.key, required this.hijo});

  final HijoTransporte hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final cuotasAsync = ref.watch(cuotasTransporteProvider(hijo.estudianteId));
    final seleccionadas = useState<Set<int>>({});
    final yaPreseleccionado = useRef(false);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Transporte',
                subtitulo: hijo.nombreCompleto,
                trailingIcon: Icons.directions_bus_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () => ref.refresh(
                    cuotasTransporteProvider(hijo.estudianteId).future,
                  ),
                  child: cuotasAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (error, _) => _ErrorState(
                      onRetry: () => ref.invalidate(
                        cuotasTransporteProvider(hijo.estudianteId),
                      ),
                    ),
                    data: (cuotas) {
                      if (cuotas.isEmpty) {
                        return const _EmptyState();
                      }

                      final pagables = cuotas
                          .where((c) =>
                              c.estado == 'vencido' || c.estado == 'pendiente')
                          .toList()
                        ..sort((a, b) =>
                            a.fechaVencimiento.compareTo(b.fechaVencimiento));
                      final vencidas =
                          pagables.where((c) => c.estado == 'vencido').toList();
                      final pagadas = cuotas
                          .where((c) =>
                              c.estado == 'pagado' ||
                              c.estado == 'pagado_parcial')
                          .toList();

                      if (!yaPreseleccionado.value && pagables.isNotEmpty) {
                        yaPreseleccionado.value = true;
                        Future.microtask(() {
                          seleccionadas.value =
                              vencidas.map((c) => c.pagoId).toSet();
                        });
                      }

                      final idsPagables = pagables.map((c) => c.pagoId).toSet();
                      final todasSeleccionadas = idsPagables.isNotEmpty &&
                          idsPagables
                              .every((id) => seleccionadas.value.contains(id));
                      final cuotasSeleccionadas = pagables
                          .where((c) => seleccionadas.value.contains(c.pagoId))
                          .toList();
                      final totalSeleccionado =
                          cuotasSeleccionadas.fold<double>(
                        0,
                        (s, c) => s + c.montoFinal,
                      );
                      final soloVencidasSeleccionadas =
                          cuotasSeleccionadas.isNotEmpty &&
                              cuotasSeleccionadas
                                  .every((c) => c.estado == 'vencido');

                      void toggle(int id) {
                        final next = {...seleccionadas.value};
                        next.contains(id) ? next.remove(id) : next.add(id);
                        seleccionadas.value = next;
                      }

                      void toggleTodas() {
                        seleccionadas.value =
                            todasSeleccionadas ? {} : idsPagables;
                      }

                      Future<void> pagarSeleccionadas() async {
                        final ids =
                            cuotasSeleccionadas.map((c) => c.pagoId).toList();
                        bool? pagado;
                        if (ids.length == 1) {
                          pagado = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  QrPagoTransporteScreen(pagoId: ids.first),
                            ),
                          );
                        } else {
                          pagado = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  QrPagoTransporteFamiliarScreen(cuotaIds: ids),
                            ),
                          );
                        }
                        if (pagado == true) {
                          seleccionadas.value = {};
                          yaPreseleccionado.value = false;
                          ref.invalidate(
                            cuotasTransporteProvider(hijo.estudianteId),
                          );
                        }
                      }

                      return Column(
                        children: [
                          Expanded(
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 24),
                              children: [
                                EstadoCuotasTransporteHeader(cuotas: cuotas),
                                if (pagables.isNotEmpty) ...[
                                  const SizedBox(height: 18),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      0,
                                      18,
                                      6,
                                    ),
                                    child: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Cuotas pendientes',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: p.titleColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: vencidas.isNotEmpty
                                                ? const Color(0xFFEF4444)
                                                : p.accent,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            '${pagables.length}',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: vencidas.isNotEmpty
                                                  ? Colors.white
                                                  : (p.accent.computeLuminance() >
                                                          0.55
                                                      ? const Color(0xFF0A0A0A)
                                                      : Colors.white),
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: toggleTodas,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 4,
                                            ),
                                            child: Text(
                                              todasSeleccionadas
                                                  ? 'Ninguna'
                                                  : 'Todas',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: accentText,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...pagables.asMap().entries.map(
                                        (entry) =>
                                            CuotaTransporteSeleccionableCard(
                                          cuota: entry.value,
                                          indice: entry.key + 1,
                                          seleccionada: seleccionadas.value
                                              .contains(entry.value.pagoId),
                                          onToggle: () =>
                                              toggle(entry.value.pagoId),
                                        ),
                                      ),
                                ],
                                if (pagadas.isNotEmpty) ...[
                                  const SizedBox(height: 20),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      0,
                                      18,
                                      6,
                                    ),
                                    child: Text(
                                      'Pagadas (${pagadas.length})',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: p.titleColor,
                                      ),
                                    ),
                                  ),
                                  ...pagadas.map(
                                    (c) => CuotaTransporteCard(cuota: c),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (pagables.isNotEmpty)
                            _BarraPago(
                              cantidad: cuotasSeleccionadas.length,
                              total: totalSeleccionado,
                              soloVencidas: soloVencidasSeleccionadas,
                              onPagar: cuotasSeleccionadas.isEmpty
                                  ? null
                                  : pagarSeleccionadas,
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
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
    final p = SelectorHijosPalette.of(context);
    final habilitado = onPagar != null;
    final btnColor = soloVencidas ? const Color(0xFFEF4444) : p.accent;
    final btnFg = btnColor.computeLuminance() > 0.55
        ? const Color(0xFF0A0A0A)
        : Colors.white;
    final etiqueta = cantidad == 0
        ? 'Seleccioná cuotas para pagar'
        : soloVencidas
            ? 'Pagar $cantidad ${cantidad == 1 ? 'vencida' : 'vencidas'} — Bs ${total.toStringAsFixed(2)}'
            : 'Pagar $cantidad ${cantidad == 1 ? 'cuota' : 'cuotas'} — Bs ${total.toStringAsFixed(2)}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border(
          top: BorderSide(
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.12)
                : p.accent.withValues(alpha: 0.14),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.40 : 0.07),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            onPressed: onPagar,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              backgroundColor: habilitado ? btnColor : null,
              foregroundColor: habilitado ? btnFg : null,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              etiqueta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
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
          child: const SelectorHijosStateCard(
            icon: Icons.directions_bus_outlined,
            mensaje: 'Tu hijo no tiene cuotas de transporte registradas.',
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
          child: SelectorHijosStateCard(
            icon: Icons.error_outline_rounded,
            mensaje: 'No pudimos cargar las cuotas de transporte.',
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}
