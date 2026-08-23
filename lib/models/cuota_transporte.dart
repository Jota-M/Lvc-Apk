/// Cuota mensual de transporte — análoga a [Mensualidad]. El backend no
/// devuelve un "número de cuota" propio (a diferencia de mensualidades),
/// así que el orden dentro de la lista (ya viene ordenada por
/// fecha_vencimiento ASC) hace las veces de número visual en la UI.
class CuotaTransporte {
  final int pagoId;
  final String codigoPago;
  final String mesCorrespondiente;
  final DateTime fechaVencimiento;
  final double montoOriginal;
  final double montoRecargo;
  final double montoFinal;
  final String estado; // pendiente | pagado | pagado_parcial | vencido | cancelado | anulado
  final bool tieneQrActivo;

  CuotaTransporte({
    required this.pagoId,
    required this.codigoPago,
    required this.mesCorrespondiente,
    required this.fechaVencimiento,
    required this.montoOriginal,
    required this.montoRecargo,
    required this.montoFinal,
    required this.estado,
    required this.tieneQrActivo,
  });

  factory CuotaTransporte.fromJson(Map<String, dynamic> json) => CuotaTransporte(
    pagoId: json['pago_id'],
    codigoPago: json['codigo_pago'] ?? '',
    mesCorrespondiente: json['mes_correspondiente'] ?? '',
    fechaVencimiento: DateTime.parse(json['fecha_vencimiento']),
    montoOriginal: double.tryParse('${json['monto_original']}') ?? 0,
    montoRecargo: double.tryParse('${json['monto_recargo']}') ?? 0,
    montoFinal: double.tryParse('${json['monto_final']}') ?? 0,
    estado: json['estado'] ?? 'pendiente',
    tieneQrActivo: json['tiene_qr_activo'] ?? false,
  );
}