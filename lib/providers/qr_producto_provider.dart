import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../services/padre_producto_service.dart';
import 'qr_provider.dart' show QrFlowStatus, QrFlowState;

/// Mismo patrón que QrTransporteFlowNotifier. Productos no tiene
/// endpoint de cancelar-qr — el pedido simplemente vence solo si no se
/// paga antes de fecha_limite_pago, así que acá no hay `cancelar()`
/// remoto: "Cancelar" en la UI solo cierra la pantalla localmente.
class QrProductoFlowNotifier extends FamilyNotifier<QrFlowState, int> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrFlowState build(int pedidoId) {
    ref.onDispose(() => _pollTimer?.cancel());
    _generarQr(pedidoId);
    return const QrFlowState(status: QrFlowStatus.cargando);
  }

  Future<void> _generarQr(int pedidoId) async {
    try {
      final qr = await PadreProductoService.generarQr(pedidoId);
      state = QrFlowState(status: QrFlowStatus.activo, qr: qr);
      _iniciarPolling(pedidoId);
    } catch (e) {
      state = QrFlowState(
        status: QrFlowStatus.error,
        mensajeError: 'No se pudo generar el QR. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(int pedidoId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadreProductoService.verificarEstadoQr(pedidoId);
        switch (estado) {
          case EstadoQr.pagado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrFlowStatus.pagado);
            break;
          case EstadoQr.expirado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrFlowStatus.expirado);
            break;
          case EstadoQr.pendiente:
          case EstadoQr.desconocido:
            break;
        }
      } catch (_) {}
    });
  }

  Future<void> reintentar(int pedidoId) async {
    state = const QrFlowState(status: QrFlowStatus.cargando);
    await _generarQr(pedidoId);
  }
}

final qrProductoFlowProvider =
NotifierProvider.family<QrProductoFlowNotifier, QrFlowState, int>(
  QrProductoFlowNotifier.new,
);