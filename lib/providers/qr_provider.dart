import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../services/padre_pagos_service.dart';

enum QrFlowStatus { cargando, activo, pagado, expirado, error }

class QrFlowState {
  final QrFlowStatus status;
  final QrPago? qr;
  final String? mensajeError;

  const QrFlowState({required this.status, this.qr, this.mensajeError});

  QrFlowState copyWith({
    QrFlowStatus? status,
    QrPago? qr,
    String? mensajeError,
  }) {
    return QrFlowState(
      status: status ?? this.status,
      qr: qr ?? this.qr,
      mensajeError: mensajeError,
    );
  }
}

class QrFlowNotifier extends FamilyNotifier<QrFlowState, int> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrFlowState build(int mensualidadId) {
    ref.onDispose(() => _pollTimer?.cancel());
    _generarQr(mensualidadId);
    return const QrFlowState(status: QrFlowStatus.cargando);
  }

  Future<void> _generarQr(int mensualidadId) async {
    try {
      final qr = await PadrePagosService.generarQr(mensualidadId);
      state = QrFlowState(status: QrFlowStatus.activo, qr: qr);
      _iniciarPolling(mensualidadId);
    } catch (e) {
      state = QrFlowState(
        status: QrFlowStatus.error,
        mensajeError: 'No se pudo generar el QR. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(int mensualidadId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadrePagosService.verificarEstadoQr(mensualidadId);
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
        // un fallo de red puntual en el polling no corta el flujo;
        // se reintenta en el próximo tick
      }
    });
  }

  Future<void> cancelar(int mensualidadId) async {
    _pollTimer?.cancel();
    try {
      await PadrePagosService.cancelarQr(mensualidadId);
    } catch (_) {
      // si falla la cancelación en el servidor igual salimos del flujo local
    }
  }

  Future<void> reintentar(int mensualidadId) async {
    state = const QrFlowState(status: QrFlowStatus.cargando);
    await _generarQr(mensualidadId);
  }
}

final qrFlowProvider =
NotifierProvider.family<QrFlowNotifier, QrFlowState, int>(
  QrFlowNotifier.new,
);