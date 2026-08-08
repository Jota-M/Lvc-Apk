class QrPago {
  final String imagenQr;
  final String alias;
  final double monto;
  final String? mes;
  final String? estudiante;
  final DateTime qrExpiracion;

  QrPago({
    required this.imagenQr,
    required this.alias,
    required this.monto,
    this.mes,
    this.estudiante,
    required this.qrExpiracion,
  });

  factory QrPago.fromJson(Map<String, dynamic> json) => QrPago(
    imagenQr: json['imagenQr'],
    alias: json['alias'],
    monto: double.tryParse('${json['monto']}') ?? 0,
    mes: json['mes'],
    estudiante: json['estudiante'],
    qrExpiracion: DateTime.parse(json['qr_expiracion']),
  );
}

/// Resultado de estado-qr: PAGADO | PENDIENTE | EXPIRADO
enum EstadoQr { pagado, pendiente, expirado, desconocido }

EstadoQr estadoQrFromString(String value) {
  switch (value) {
    case 'PAGADO':
      return EstadoQr.pagado;
    case 'PENDIENTE':
      return EstadoQr.pendiente;
    case 'EXPIRADO':
      return EstadoQr.expirado;
    default:
      return EstadoQr.desconocido;
  }
}