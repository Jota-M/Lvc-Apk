/// Hijo con asignación de transporte activa — análogo a [Hijo] pero para
/// el módulo de transporte, que tiene su propio set de campos (ruta,
/// parada, costo) y no comparte tabla con mensualidades.
class HijoTransporte {
  final int estudianteId;
  final String estudianteCodigo;
  final String nombres;
  final String apellidos;
  final String? fotoUrl;
  final int asignacionId;
  final double costoMensual;
  final String rutaNombre;
  final String? paradaNombre;
  final int totalCuotas;
  final int cuotasPagadas;
  final int cuotasPendientes;

  HijoTransporte({
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.nombres,
    required this.apellidos,
    this.fotoUrl,
    required this.asignacionId,
    required this.costoMensual,
    required this.rutaNombre,
    this.paradaNombre,
    required this.totalCuotas,
    required this.cuotasPagadas,
    required this.cuotasPendientes,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory HijoTransporte.fromJson(Map<String, dynamic> json) => HijoTransporte(
    estudianteId: int.tryParse('${json['estudiante_id']}') ?? 0,
    estudianteCodigo: json['estudiante_codigo'] ?? '',
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    fotoUrl: json['foto_url'],
    asignacionId: int.tryParse('${json['asignacion_id']}') ?? 0,
    costoMensual: double.tryParse('${json['costo_mensual']}') ?? 0,
    rutaNombre: json['ruta_nombre'] ?? '',
    paradaNombre: json['parada_nombre'],
    // COUNT() de Postgres llega como String — mismo patrón que en Hijo.
    totalCuotas: int.tryParse('${json['total_cuotas']}') ?? 0,
    cuotasPagadas: int.tryParse('${json['cuotas_pagadas']}') ?? 0,
    cuotasPendientes: int.tryParse('${json['cuotas_pendientes']}') ?? 0,
  );
}