import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/qr_pago.dart';
import '../models/qr_pago_multiple.dart';
import '../services/padre_pagos_service.dart';

enum QrMultiFlowStatus { idle, cargando, activo, pagado, expirado, error }

class QrMultiFlowState {
  final QrMultiFlowStatus status;
  final QrPagoMultiple? qr;
  final String? mensajeError;

  const QrMultiFlowState({required this.status, this.qr, this.mensajeError});

  QrMultiFlowState copyWith({QrMultiFlowStatus? status, QrPagoMultiple? qr, String? mensajeError}) {
    return QrMultiFlowState(
      status: status ?? this.status,
      qr: qr ?? this.qr,
      mensajeError: mensajeError,
    );
  }
}

class QrMultiFlowNotifier extends Notifier<QrMultiFlowState> {
  Timer? _pollTimer;
  static const _intervaloPolling = Duration(seconds: 4);

  @override
  QrMultiFlowState build() {
    ref.onDispose(() => _pollTimer?.cancel());
    return const QrMultiFlowState(status: QrMultiFlowStatus.idle);
  }

  Future<void> iniciar({required int estudianteId, required List<int> mensualidadIds}) async {
    state = const QrMultiFlowState(status: QrMultiFlowStatus.cargando);
    try {
      final qr = await PadrePagosService.generarQrMultiple(
        estudianteId: estudianteId,
        mensualidadIds: mensualidadIds,
      );
      state = QrMultiFlowState(status: QrMultiFlowStatus.activo, qr: qr);
      _iniciarPolling(qr.alias);
    } catch (e) {
      state = const QrMultiFlowState(
        status: QrMultiFlowStatus.error,
        mensajeError: 'No se pudo generar el QR. Probá de nuevo.',
      );
    }
  }

  void _iniciarPolling(String alias) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) async {
      try {
        final estado = await PadrePagosService.verificarEstadoQrMultiple(alias);
        switch (estado) {
          case EstadoQr.pagado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrMultiFlowStatus.pagado);
            break;
          case EstadoQr.expirado:
            _pollTimer?.cancel();
            state = state.copyWith(status: QrMultiFlowStatus.expirado);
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
      await PadrePagosService.cancelarQrMultiple(ids);
    } catch (_) {
      // igual salimos del flujo local aunque falle la cancelación remota
    }
  }

  Future<void> reintentar({required int estudianteId, required List<int> mensualidadIds}) {
    return iniciar(estudianteId: estudianteId, mensualidadIds: mensualidadIds);
  }
}

final qrMultiFlowProvider =
NotifierProvider<QrMultiFlowNotifier, QrMultiFlowState>(QrMultiFlowNotifier.new);