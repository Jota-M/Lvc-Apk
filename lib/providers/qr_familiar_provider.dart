import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../models/qr_pago_familiar.dart';
import '../services/padre_pagos_service.dart';

enum QrFamiliarFlowStatus { idle, cargando, activo, pagado, expirado, error }

class QrFamiliarFlowState {
  final QrFamiliarFlowStatus status;
  final QrPagoFamiliar? qr;
  final String? mensajeError;

  const QrFamiliarFlowState({required this.status, this.qr, this.mensajeError});

  QrFamiliarFlowState copyWith({
    QrFamiliarFlowStatus? status,
    QrPagoFamiliar? qr,
    String? mensajeError,
  }) {
    return QrFamiliarFlowState(
      status: status ?? this.status,
      qr: qr ?? this.qr,
      mensajeError: mensajeError,
    );
  }
}

/// Mismo patrón que QrMultiFlowNotifier, pero para mensualidades de
/// varios hijos combinadas en un solo QR ("pago familiar").
class QrFamiliarFlowNotifier extends Notifier<QrFamiliarFlowState> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrFamiliarFlowState build() {
    ref.onDispose(() => _pollTimer?.cancel());
    return const QrFamiliarFlowState(status: QrFamiliarFlowStatus.idle);
  }

  Future<void> iniciar(List<int> mensualidadIds) async {
    state = const QrFamiliarFlowState(status: QrFamiliarFlowStatus.cargando);
    try {
      final qr = await PadrePagosService.generarQrFamiliar(mensualidadIds);
      state = QrFamiliarFlowState(status: QrFamiliarFlowStatus.activo, qr: qr);
      _iniciarPolling(qr.alias);
    } catch (e) {
      state = const QrFamiliarFlowState(
        status: QrFamiliarFlowStatus.error,
        mensajeError: 'No se pudo generar el QR familiar. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(String alias) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadrePagosService.verificarEstadoQrFamiliar(alias);
        switch (estado) {
          case EstadoQr.pagado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrFamiliarFlowStatus.pagado);
            break;
          case EstadoQr.expirado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrFamiliarFlowStatus.expirado);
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
    final ids = state.qr?.mensualidadIds ?? [];
    try {
      await PadrePagosService.cancelarQrFamiliar(ids);
    } catch (_) {
      // igual salimos del flujo local aunque falle la cancelación remota
    }
  }

  Future<void> reintentar(List<int> mensualidadIds) {
    return iniciar(mensualidadIds);
  }
}

final qrFamiliarFlowProvider =
NotifierProvider<QrFamiliarFlowNotifier, QrFamiliarFlowState>(QrFamiliarFlowNotifier.new);
