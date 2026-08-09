class QrPagoMultiple {
  final String imagenQr;
  final String alias;
  final double montoTotal;
  final String meses;
  final int cantidadMeses;
  final String estudiante;
  final DateTime qrExpiracion;
  final List<int> mensualidadIds;

  QrPagoMultiple({
    required this.imagenQr,
    required this.alias,
    required this.montoTotal,
    required this.meses,
    required this.cantidadMeses,
    required this.estudiante,
    required this.qrExpiracion,
    required this.mensualidadIds,
  });

  factory QrPagoMultiple.fromJson(Map<String, dynamic> json) => QrPagoMultiple(
    imagenQr: json['imagenQr'],
    alias: json['alias'],
    montoTotal: double.tryParse('${json['monto_total']}') ?? 0,
    meses: json['meses'] ?? '',
    cantidadMeses: json['cantidad_meses'] ?? 0,
    estudiante: json['estudiante'] ?? '',
    qrExpiracion: DateTime.parse(json['qr_expiracion']),
    mensualidadIds: (json['mensualidad_ids'] as List).map((e) => e as int).toList(),
  );
}