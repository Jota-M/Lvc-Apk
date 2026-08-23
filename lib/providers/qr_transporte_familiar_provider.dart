import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../models/qr_transporte_familiar.dart';
import '../services/padre_transporte_service.dart';

enum QrTransporteFamiliarFlowStatus { idle, cargando, activo, pagado, expirado, error }

class QrTransporteFamiliarFlowState {
  final QrTransporteFamiliarFlowStatus status;
  final QrTransporteFamiliar? qr;
  final String? mensajeError;

  const QrTransporteFamiliarFlowState({required this.status, this.qr, this.mensajeError});

  QrTransporteFamiliarFlowState copyWith({
    QrTransporteFamiliarFlowStatus? status,
    QrTransporteFamiliar? qr,
    String? mensajeError,
  }) {
    return QrTransporteFamiliarFlowState(
      status: status ?? this.status,
      qr: qr ?? this.qr,
      mensajeError: mensajeError,
    );
  }
}

/// Mismo patrón que QrFamiliarFlowNotifier (mensualidades), pero para
/// cuotas de transporte combinadas (mismo hijo o varios) en un QR.
class QrTransporteFamiliarFlowNotifier extends Notifier<QrTransporteFamiliarFlowState> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrTransporteFamiliarFlowState build() {
    ref.onDispose(() => _pollTimer?.cancel());
    return const QrTransporteFamiliarFlowState(status: QrTransporteFamiliarFlowStatus.idle);
  }

  Future<void> iniciar(List<int> pagoIds) async {
    state = const QrTransporteFamiliarFlowState(status: QrTransporteFamiliarFlowStatus.cargando);
    try {
      final qr = await PadreTransporteService.generarQrFamiliar(pagoIds);
      state = QrTransporteFamiliarFlowState(status: QrTransporteFamiliarFlowStatus.activo, qr: qr);
      _iniciarPolling(qr.alias);
    } catch (e) {
      state = const QrTransporteFamiliarFlowState(
        status: QrTransporteFamiliarFlowStatus.error,
        mensajeError: 'No se pudo generar el QR. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(String alias) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadreTransporteService.verificarEstadoQrFamiliar(alias);
        switch (estado) {
          case EstadoQr.pagado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrTransporteFamiliarFlowStatus.pagado);
            break;
          case EstadoQr.expirado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrTransporteFamiliarFlowStatus.expirado);
            break;
          case EstadoQr.pendiente:
          case EstadoQr.desconocido:
            break;
        }
      } catch (_) {
        // fallo puntual de red, se reintenta en el próximo tick
      }
    });
  }

  Future<void> cancelar() async {
    _pollTimer?.cancel();
    final ids = state.qr?.cuotaIds ?? [];
    try {
      await PadreTransporteService.cancelarQrFamiliar(ids);
    } catch (_) {
      // igual salimos del flujo local aunque falle la cancelación remota
    }
  }

  Future<void> reintentar(List<int> pagoIds) => iniciar(pagoIds);
}

final qrTransporteFamiliarFlowProvider =
NotifierProvider<QrTransporteFamiliarFlowNotifier, QrTransporteFamiliarFlowState>(
  QrTransporteFamiliarFlowNotifier.new,
);