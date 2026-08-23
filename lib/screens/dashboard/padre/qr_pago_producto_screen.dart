import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/qr_producto_provider.dart';
import '../../../providers/qr_provider.dart' show QrFlowStatus, QrFlowState;
import '../../../utils/qr_share_helper.dart';

class QrPagoProductoScreen extends ConsumerWidget {
  const QrPagoProductoScreen({super.key, required this.pedidoId});

  final int pedidoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(qrProductoFlowProvider(pedidoId));

    ref.listen(qrProductoFlowProvider(pedidoId), (previous, next) {
      if (next.status == QrFlowStatus.pagado &&
          previous?.status != QrFlowStatus.pagado) {
        Future.delayed(const Duration(seconds: 2), () {
          if (context.mounted) Navigator.of(context).pop(true);
        });
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Pagar pedido')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: _buildContent(context, ref, flow)),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, QrFlowState flow) {
    switch (flow.status) {
      case QrFlowStatus.cargando:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generando QR...'),
          ],
        );

      case QrFlowStatus.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(flow.mensajeError ?? 'Ocurrió un error.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrProductoFlowProvider(pedidoId).notifier).reintentar(pedidoId),
              child: const Text('Reintentar'),
            ),
          ],
        );

      case QrFlowStatus.pagado:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 56, color: Colors.green),
            SizedBox(height: 16),
            Text('¡Pago confirmado!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Tu pedido ya está pagado.'),
          ],
        );

      case QrFlowStatus.expirado:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_off_outlined, size: 44, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('El QR expiró.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrProductoFlowProvider(pedidoId).notifier).reintentar(pedidoId),
              child: const Text('Generar uno nuevo'),
            ),
          ],
        );

      case QrFlowStatus.activo:
        final qr = flow.qr!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (qr.estudiante != null)
              Text(qr.estudiante!, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Bs ${qr.monto.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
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
                nombreArchivo: 'qr_pedido_$pedidoId',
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
            Text(
              'Tenés 48h para pagar. Si no lo hacés a tiempo, el pedido se libera '
                  'y podés volver a intentarlo desde "Mis pedidos".',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55)),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              // No hay endpoint de cancelar-qr para productos: esto solo
              // cierra la pantalla, el pedido queda pendiente_pago hasta
              // su fecha_limite_pago.
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Pagar más tarde'),
            ),
          ],
        );
    }
  }
}