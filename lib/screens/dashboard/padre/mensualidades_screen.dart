import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../providers/mensualidades_provider.dart';
import '../../../widgets/estado_pagos_header.dart';
import '../../../widgets/mensualidad_card.dart';
import '../../../widgets/mensualidad_seleccionable_card.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'historial_pagos_screen.dart';
import 'qr_pago_multiple_screen.dart';
import 'qr_pago_screen.dart';

/// Estado de pagos de un hijo con mensualidades seleccionables para pagar
/// juntas en un mismo QR y acceso al historial/facturas.
class MensualidadesScreen extends HookConsumerWidget {
  const MensualidadesScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final mensualidadesAsync =
        ref.watch(mensualidadesProvider(hijo.estudianteId));
    final seleccionadas = useState<Set<int>>({});
    final yaPreseleccionado = useRef(false);
    final accentText = p.isDark ? p.accent : p.accentDark;

    void abrirHistorial() {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => HistorialPagosScreen(hijo: hijo)),
      );
    }

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mensualidades',
                subtitulo: hijo.nombreCompleto,
                actions: [
                  IconButton(
                    icon: Icon(Icons.history_rounded, color: accentText),
                    tooltip: 'Historial y facturas',
                    onPressed: abrirHistorial,
                  ),
                ],
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () => ref
                      .refresh(mensualidadesProvider(hijo.estudianteId).future),
                  child: mensualidadesAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (error, _) => _ErrorState(
                      onRetry: () => ref.invalidate(
                        mensualidadesProvider(hijo.estudianteId),
                      ),
                    ),
                    data: (mensualidades) {
                      if (mensualidades.isEmpty) {
                        return const _EmptyState();
                      }

                      final pagables = mensualidades
                          .where((m) =>
                              m.estado == 'vencido' || m.estado == 'pendiente')
                          .toList()
                        ..sort((a, b) =>
                            a.fechaVencimiento.compareTo(b.fechaVencimiento));
                      final vencidas =
                          pagables.where((m) => m.estado == 'vencido').toList();
                      final pagadas = mensualidades
                          .where((m) => m.estado == 'pagado')
                          .toList();

                      if (!yaPreseleccionado.value && pagables.isNotEmpty) {
                        yaPreseleccionado.value = true;
                        Future.microtask(() {
                          seleccionadas.value =
                              vencidas.map((m) => m.mensualidadId).toSet();
                        });
                      }

                      final idsPagables =
                          pagables.map((m) => m.mensualidadId).toSet();
                      final todasSeleccionadas = idsPagables.isNotEmpty &&
                          idsPagables
                              .every((id) => seleccionadas.value.contains(id));
                      final mensSeleccionadas = pagables
                          .where((m) =>
                              seleccionadas.value.contains(m.mensualidadId))
                          .toList();
                      final totalSeleccionado = mensSeleccionadas.fold<double>(
                        0,
                        (s, m) => s + m.montoFinal,
                      );
                      final soloVencidasSeleccionadas =
                          mensSeleccionadas.isNotEmpty &&
                              mensSeleccionadas
                                  .every((m) => m.estado == 'vencido');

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
                        final ids = mensSeleccionadas
                            .map((m) => m.mensualidadId)
                            .toList();
                        bool? pagado;
                        if (ids.length == 1) {
                          pagado = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  QrPagoScreen(mensualidadId: ids.first),
                            ),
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
                          ref.invalidate(
                            mensualidadesProvider(hijo.estudianteId),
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
                                EstadoPagosHeader(mensualidades: mensualidades),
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
                                            vencidas.isNotEmpty
                                                ? 'Mensualidades vencidas'
                                                : 'Mensualidades pendientes',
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
                                  ...pagables.map(
                                    (m) => MensualidadSeleccionableCard(
                                      mensualidad: m,
                                      seleccionada: seleccionadas.value
                                          .contains(m.mensualidadId),
                                      onToggle: () => toggle(m.mensualidadId),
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
                                    child: Row(
                                      children: [
                                        Text(
                                          'Pagadas (${pagadas.length})',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: p.titleColor,
                                          ),
                                        ),
                                        const Spacer(),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: abrirHistorial,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 4,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  'Historial',
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: accentText,
                                                  ),
                                                ),
                                                const SizedBox(width: 2),
                                                Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 16,
                                                  color: accentText,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  ...pagadas.map(
                                    (m) => MensualidadCard(
                                      mensualidad: m,
                                      onTap: abrirHistorial,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (pagables.isNotEmpty)
                            _BarraPago(
                              cantidad: mensSeleccionadas.length,
                              total: totalSeleccionado,
                              soloVencidas: soloVencidasSeleccionadas,
                              onPagar: mensSeleccionadas.isEmpty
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
        ? 'Seleccioná mensualidades para pagar'
        : soloVencidas
            ? 'Pagar $cantidad ${cantidad == 1 ? 'vencida' : 'vencidas'} — Bs ${total.toStringAsFixed(2)}'
            : 'Pagar $cantidad ${cantidad == 1 ? 'mensualidad' : 'mensualidades'} — Bs ${total.toStringAsFixed(2)}';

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
            icon: Icons.receipt_long_outlined,
            mensaje: 'Tu hijo no tiene mensualidades registradas.',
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
            mensaje: 'No pudimos cargar las mensualidades.',
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}
