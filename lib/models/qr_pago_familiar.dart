class HijoPagoFamiliar {
  final String nombres;
  final String apellidos;
  final List<String> meses;
  final double monto;

  HijoPagoFamiliar({
    required this.nombres,
    required this.apellidos,
    required this.meses,
    required this.monto,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory HijoPagoFamiliar.fromJson(Map<String, dynamic> json) => HijoPagoFamiliar(
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    meses: (json['meses'] as List? ?? []).map((e) => '$e').toList(),
    monto: double.tryParse('${json['monto']}') ?? 0,
  );
}

/// QR único que cubre mensualidades de varios hijos del mismo padre.
/// Backend: POST /padre-p/mensualidades/generar-qr-familiar
class QrPagoFamiliar {
  final String imagenQr;
  final String alias;
  final double montoTotal;
  final int cantidadMeses;
  final List<HijoPagoFamiliar> hijos;
  final DateTime qrExpiracion;
  final List<int> mensualidadIds;

  QrPagoFamiliar({
    required this.imagenQr,
    required this.alias,
    required this.montoTotal,
    required this.cantidadMeses,
    required this.hijos,
    required this.qrExpiracion,
    required this.mensualidadIds,
  });

  factory QrPagoFamiliar.fromJson(Map<String, dynamic> json) => QrPagoFamiliar(
    imagenQr: json['imagenQr'],
    alias: json['alias'],
    montoTotal: double.tryParse('${json['monto_total']}') ?? 0,
    cantidadMeses: json['cantidad_meses'] ?? 0,
    hijos: (json['hijos'] as List? ?? [])
        .map((e) => HijoPagoFamiliar.fromJson(e as Map<String, dynamic>))
        .toList(),
    qrExpiracion: DateTime.parse(json['qr_expiracion']),
    mensualidadIds: (json['mensualidad_ids'] as List).map((e) => e as int).toList(),
  );
}
