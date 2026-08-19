import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../../providers/qr_multi_provider.dart';
import '../../../utils/qr_share_helper.dart';

class QrPagoMultipleScreen extends HookConsumerWidget {
  const QrPagoMultipleScreen({
    super.key,
    required this.estudianteId,
    required this.mensualidadIds,
  });

  final int estudianteId;
  final List<int> mensualidadIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flow = ref.watch(qrMultiFlowProvider);

    useEffect(() {
      Future.microtask(() => ref.read(qrMultiFlowProvider.notifier).iniciar(
        estudianteId: estudianteId,
        mensualidadIds: mensualidadIds,
      ));
      return null;
    }, const []);

    ref.listen(qrMultiFlowProvider, (previous, next) {
      if (next.status == QrMultiFlowStatus.pagado &&
          previous?.status != QrMultiFlowStatus.pagado) {
        Future.delayed(const Duration(seconds: 2), () {
          if (context.mounted) Navigator.of(context).pop(true);
        });
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Pagar mensualidades')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(child: _buildContent(context, ref, flow)),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, QrMultiFlowState flow) {
    switch (flow.status) {
      case QrMultiFlowStatus.idle:
      case QrMultiFlowStatus.cargando:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Generando QR...'),
          ],
        );

      case QrMultiFlowStatus.error:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(flow.mensajeError ?? 'Ocurrió un error.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrMultiFlowProvider.notifier).reintentar(
                estudianteId: estudianteId,
                mensualidadIds: mensualidadIds,
              ),
              child: const Text('Reintentar'),
            ),
          ],
        );

      case QrMultiFlowStatus.pagado:
        return const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 56, color: Colors.green),
            SizedBox(height: 16),
            Text('¡Pago confirmado!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Tus mensualidades quedaron al día.'),
          ],
        );

      case QrMultiFlowStatus.expirado:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_off_outlined, size: 44, color: Colors.orange),
            const SizedBox(height: 12),
            const Text('El QR expiró.', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => ref.read(qrMultiFlowProvider.notifier).reintentar(
                estudianteId: estudianteId,
                mensualidadIds: mensualidadIds,
              ),
              child: const Text('Generar uno nuevo'),
            ),
          ],
        );

      case QrMultiFlowStatus.activo:
        final qr = flow.qr!;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(qr.estudiante, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              qr.meses,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 4),
            Text('Bs ${qr.montoTotal.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text('${qr.cantidadMeses} mensualidad${qr.cantidadMeses == 1 ? '' : 'es'}',
                style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55))),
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
                nombreArchivo: 'qr_mensualidades_$estudianteId',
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
                const Text('Escaneá el QR con la app de tu banco. Verificando pago...'),
              ],
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () async {
                await ref.read(qrMultiFlowProvider.notifier).cancelar();
                if (context.mounted) Navigator.of(context).pop(false);
              },
              child: const Text('Cancelar'),
            ),
          ],
        );
    }
  }
}