/// QR único que cubre varias cuotas de transporte — de un mismo hijo o
/// de varios (el endpoint no distingue, solo exige mínimo 2 cuotas).
/// Backend: POST /padre-p/transporte/cuotas/generar-qr-familiar
///
/// Nota: a diferencia de QrPagoFamiliar (mensualidades), acá el backend
/// no devuelve un "cantidad_meses" explícito ni usa la key
/// "mensualidad_ids" — usa "pago_ids". Por eso es un modelo aparte y no
/// se reutiliza QrPagoFamiliar.
class HijoTransporteFamiliar {
  final String nombres;
  final String apellidos;
  final List<String> meses;
  final double monto;

  HijoTransporteFamiliar({
    required this.nombres,
    required this.apellidos,
    required this.meses,
    required this.monto,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory HijoTransporteFamiliar.fromJson(Map<String, dynamic> json) => HijoTransporteFamiliar(
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    meses: (json['meses'] as List? ?? []).map((e) => '$e').toList(),
    monto: double.tryParse('${json['monto']}') ?? 0,
  );
}

class QrTransporteFamiliar {
  final String imagenQr;
  final String alias;
  final double montoTotal;
  final List<HijoTransporteFamiliar> hijos;
  final DateTime qrExpiracion;
  final List<int> cuotaIds;

  QrTransporteFamiliar({
    required this.imagenQr,
    required this.alias,
    required this.montoTotal,
    required this.hijos,
    required this.qrExpiracion,
    required this.cuotaIds,
  });

  /// El backend no manda un total de cuotas aparte — se deduce de
  /// cuántos pago_ids se combinaron en este QR.
  int get cantidadCuotas => cuotaIds.length;

  factory QrTransporteFamiliar.fromJson(Map<String, dynamic> json) => QrTransporteFamiliar(
    imagenQr: json['imagenQr'],
    alias: json['alias'],
    montoTotal: double.tryParse('${json['monto_total']}') ?? 0,
    hijos: (json['hijos'] as List? ?? [])
        .map((e) => HijoTransporteFamiliar.fromJson(e as Map<String, dynamic>))
        .toList(),
    qrExpiracion: DateTime.parse(json['qr_expiracion']),
    cuotaIds: (json['pago_ids'] as List).map((e) => e as int).toList(),
  );
}