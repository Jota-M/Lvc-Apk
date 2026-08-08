class Mensualidad {
  final int mensualidadId;
  final int numeroCuota;
  final String mesCorrespondiente;
  final DateTime fechaVencimiento;
  final double montoFinal;
  final String estado; // pendiente | pagado | vencido | anulado
  final bool tieneQrActivo;

  Mensualidad({
    required this.mensualidadId,
    required this.numeroCuota,
    required this.mesCorrespondiente,
    required this.fechaVencimiento,
    required this.montoFinal,
    required this.estado,
    required this.tieneQrActivo,
  });

  factory Mensualidad.fromJson(Map<String, dynamic> json) => Mensualidad(
    mensualidadId: json['mensualidad_id'],
    numeroCuota: json['numero_cuota'],
    mesCorrespondiente: json['mes_correspondiente'] ?? '',
    fechaVencimiento: DateTime.parse(json['fecha_vencimiento']),
    montoFinal: double.tryParse('${json['monto_final']}') ?? 0,
    estado: json['estado'] ?? 'pendiente',
    tieneQrActivo: json['tiene_qr_activo'] ?? false,
  );
}