/// Representa una solicitud de factura hecha por el padre sobre un pago
/// puntual. Espeja `SolicitudFactura` del frontend web (misma API).
class SolicitudFactura {
  final int id;
  final int pagoMensualidadId;
  final String estado; // pendiente | completada
  final String? facturaUrl;
  final DateTime fechaSolicitud;
  final DateTime? fechaSubida;
  final String mesCorrespondiente;
  final String codigoPago;
  final double montoPagado;

  SolicitudFactura({
    required this.id,
    required this.pagoMensualidadId,
    required this.estado,
    this.facturaUrl,
    required this.fechaSolicitud,
    this.fechaSubida,
    required this.mesCorrespondiente,
    required this.codigoPago,
    required this.montoPagado,
  });

  bool get estaPendiente => estado == 'pendiente';
  bool get estaCompletada => estado == 'completada' && facturaUrl != null;

  factory SolicitudFactura.fromJson(Map<String, dynamic> json) => SolicitudFactura(
    id: json['id'],
    pagoMensualidadId: int.tryParse('${json['pago_mensualidad_id']}') ?? 0,
    estado: json['estado'] ?? 'pendiente',
    facturaUrl: json['factura_url'],
    fechaSolicitud: DateTime.parse(json['fecha_solicitud']),
    fechaSubida: json['fecha_subida'] == null ? null : DateTime.tryParse(json['fecha_subida']),
    mesCorrespondiente: json['mes_correspondiente'] ?? '',
    codigoPago: json['codigo_pago'] ?? '',
    montoPagado: double.tryParse('${json['monto_pagado']}') ?? 0,
  );
}