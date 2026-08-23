import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../services/padre_transporte_service.dart';
import 'qr_provider.dart' show QrFlowStatus, QrFlowState;

/// Mismo patrón que QrFlowNotifier (mensualidad) pero para una cuota de
/// transporte. Reusa QrFlowState/QrFlowStatus de qr_provider.dart porque
/// la respuesta del backend tiene la misma forma (QrPago).
class QrTransporteFlowNotifier extends FamilyNotifier<QrFlowState, int> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrFlowState build(int pagoId) {
    ref.onDispose(() => _pollTimer?.cancel());
    _generarQr(pagoId);
    return const QrFlowState(status: QrFlowStatus.cargando);
  }

  Future<void> _generarQr(int pagoId) async {
    try {
      final qr = await PadreTransporteService.generarQr(pagoId);
      state = QrFlowState(status: QrFlowStatus.activo, qr: qr);
      _iniciarPolling(pagoId);
    } catch (e) {
      state = QrFlowState(
        status: QrFlowStatus.error,
        mensajeError: 'No se pudo generar el QR. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(int pagoId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadreTransporteService.verificarEstadoQr(pagoId);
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
          // seguimos esperando, no cambiamos de estado
            break;
        }
      } catch (_) {
        // fallo puntual de red en el polling; se reintenta en el próximo tick
      }
    });
  }

  Future<void> cancelar(int pagoId) async {
    _pollTimer?.cancel();
    try {
      await PadreTransporteService.cancelarQr(pagoId);
    } catch (_) {
      // igual salimos del flujo local aunque falle la cancelación remota
    }
  }

  Future<void> reintentar(int pagoId) async {
    state = const QrFlowState(status: QrFlowStatus.cargando);
    await _generarQr(pagoId);
  }
}

final qrTransporteFlowProvider =
NotifierProvider.family<QrTransporteFlowNotifier, QrFlowState, int>(
  QrTransporteFlowNotifier.new,
);