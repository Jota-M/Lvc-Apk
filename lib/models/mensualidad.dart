class Mensualidad {
  final int mensualidadId;
  final int numeroCuota;
  final String mesCorrespondiente;
  final DateTime fechaVencimiento;
  final double montoOriginal;
  final double montoBeca;
  final double montoFinal;
  final String estado; // pendiente | pagado | pagado_parcial | vencido | anulado
  final bool tieneQrActivo;

  // ── Datos del pago asociado (solo si ya se pagó) ──
  final int? pagoId;
  final String? codigoPago;
  final String? metodoPago;
  final String? aliasQr;
  final String? qrEstado; // generado | pagado | expirado | cancelado
  final DateTime? qrExpiracion;
  final String? transaccionId;
  final DateTime? fechaPago;
  final double? montoPagado;

  Mensualidad({
    required this.mensualidadId,
    required this.numeroCuota,
    required this.mesCorrespondiente,
    required this.fechaVencimiento,
    this.montoOriginal = 0,
    this.montoBeca = 0,
    required this.montoFinal,
    required this.estado,
    required this.tieneQrActivo,
    this.pagoId,
    this.codigoPago,
    this.metodoPago,
    this.aliasQr,
    this.qrEstado,
    this.qrExpiracion,
    this.transaccionId,
    this.fechaPago,
    this.montoPagado,
  });

  /// true si esta mensualidad ya está pagada y tiene un pago asociado
  /// del que se puede descargar recibo / pedir factura.
  bool get tienePagoDescargable => estado == 'pagado' && pagoId != null;

  factory Mensualidad.fromJson(Map<String, dynamic> json) => Mensualidad(
    mensualidadId: json['mensualidad_id'],
    numeroCuota: json['numero_cuota'],
    mesCorrespondiente: json['mes_correspondiente'] ?? '',
    fechaVencimiento: DateTime.parse(json['fecha_vencimiento']),
    montoOriginal: double.tryParse('${json['monto_original']}') ?? 0,
    montoBeca: double.tryParse('${json['monto_beca']}') ?? 0,
    montoFinal: double.tryParse('${json['monto_final']}') ?? 0,
    estado: json['estado'] ?? 'pendiente',
    tieneQrActivo: json['tiene_qr_activo'] ?? false,
    pagoId: json['pago_id'] == null ? null : int.tryParse('${json['pago_id']}'),
    codigoPago: json['codigo_pago'],
    metodoPago: json['metodo_pago'],
    aliasQr: json['alias_qr'],
    qrEstado: json['qr_estado'],
    qrExpiracion: json['qr_expiracion'] == null ? null : DateTime.tryParse(json['qr_expiracion']),
    transaccionId: json['transaccion_id'],
    fechaPago: json['fecha_pago'] == null ? null : DateTime.tryParse(json['fecha_pago']),
    montoPagado: json['monto_pagado'] == null ? null : double.tryParse('${json['monto_pagado']}'),
  );
}