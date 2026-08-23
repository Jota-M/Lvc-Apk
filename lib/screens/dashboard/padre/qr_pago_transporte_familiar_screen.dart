import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../../providers/qr_transporte_familiar_provider.dart';
import '../../../utils/qr_share_helper.dart';

/// Cubre tanto "varias cuotas del mismo hijo" como "cuotas de varios
/// hijos" — el backend de transporte usa el mismo endpoint familiar
/// para ambos casos (a diferencia de mensualidad, que los separa).
class QrPagoTransporteFamiliarScreen extends HookConsumerWidget {
  const QrPagoTransporteFamiliarScreen({super.key, required this.cuotaIds});

  final List<int> cuotaIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(qrTransporteFamiliarFlowProvider);

    useEffect(() {
      Future.microtask(() => ref.read(qrTransporteFamiliarFlowProvider.notifier).iniciar(cuotaIds));
      return null;
    }, const []);

    ref.listen(qrTransporteFamiliarFlowProvider, (previous, next) {
      if (next.status == QrTransporteFamiliarFlowStatus.pagado &&
          previous?.status != QrTransporteFamiliarFlowStatus.pagado) {
        Future.delayed(const Duration(seconds: 2), () {
          if (context.mounted) Navigator.of(context).pop(true);
        });
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Pagar cuotas de transporte')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: SingleChildScrollView(child: _buildContent(context, ref, flow))),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, QrTransporteFamiliarFlowState flow) {
    switch (flow.status) {
      case QrTransporteFamiliarFlowStatus.idle:
      case QrTransporteFamiliarFlowStatus.cargando:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generando QR...'),
          ],
        );

      case QrTransporteFamiliarFlowStatus.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(flow.mensajeError ?? 'Ocurrió un error.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrTransporteFamiliarFlowProvider.notifier).reintentar(cuotaIds),
              child: const Text('Reintentar'),
            ),
          ],
        );

      case QrTransporteFamiliarFlowStatus.pagado:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 56, color: Colors.green),
            SizedBox(height: 16),
            Text('¡Pago confirmado!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Las cuotas de transporte quedaron al día.', textAlign: TextAlign.center),
          ],
        );

      case QrTransporteFamiliarFlowStatus.expirado:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_off_outlined, size: 44, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('El QR expiró.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrTransporteFamiliarFlowProvider.notifier).reintentar(cuotaIds),
              child: const Text('Generar uno nuevo'),
            ),
          ],
        );

      case QrTransporteFamiliarFlowStatus.activo:
        final qr = flow.qr!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.directions_bus_filled_rounded, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 4),
            Text('Bs ${qr.montoTotal.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text('${qr.cantidadCuotas} cuota${qr.cantidadCuotas == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55))),
            const SizedBox(height: 12),
            // Desglose por hijo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: qr.hijos
                    .map((h) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.nombreCompleto,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Text(h.meses.join(', '),
                                style: TextStyle(
                                    fontSize: 11.5,
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
                          ],
                        ),
                      ),
                      Text('Bs ${h.monto.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
                ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              child: Image.memory(
                base64Decode(qr.imagenQr),
                width: 220,
                height: 220,
                gaplessPlayback: true,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => compartirQrPago(
                context: context,
                imagenQrBase64: qr.imagenQr,
                nombreArchivo: 'qr_transporte_familiar',
              ),
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text('Compartir / Guardar QR'),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.primary),
                ),
                const SizedBox(width: 10),
                const Flexible(child: Text('Escaneá el QR con la app de tu banco. Verificando pago...')),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () async {
                await ref.read(qrTransporteFamiliarFlowProvider.notifier).cancelar();
                if (context.mounted) Navigator.of(context).pop(false);
              },
              child: const Text('Cancelar'),
            ),
          ],
        );
    }
  }
}