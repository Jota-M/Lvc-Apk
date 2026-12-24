import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/solicitud_factura.dart';
import '../services/padre_pagos_service.dart';

/// Todas las solicitudes de factura del padre logueado (de todos sus
/// hijos). Se cruza por `pagoMensualidadId` en la pantalla de historial.
final solicitudesFacturaProvider =
FutureProvider.autoDispose<List<SolicitudFactura>>((ref) async {
  return PadrePagosService.obtenerSolicitudesFactura();
});

/// Igual que [solicitudesFacturaProvider] pero indexado por
/// `pago_mensualidad_id`, para lookup O(1) al pintar cada fila.
final solicitudesFacturaMapProvider =
FutureProvider.autoDispose<Map<int, SolicitudFactura>>((ref) async {
  final solicitudes = await ref.watch(solicitudesFacturaProvider.future);
  return {for (final s in solicitudes) s.pagoMensualidadId: s};
});