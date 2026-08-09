class PeriodoEvaluacion {
  final int id;
  final String nombre;
  final String? fechaInicio;
  final String? fechaFin;
  final int orden;

  PeriodoEvaluacion({
    required this.id,
    required this.nombre,
    this.fechaInicio,
    this.fechaFin,
    required this.orden,
  });

  factory PeriodoEvaluacion.fromJson(Map<String, dynamic> json) => PeriodoEvaluacion(
    id: json['id'],
    nombre: json['nombre'] ?? '',
    fechaInicio: json['fecha_inicio'],
    fechaFin: json['fecha_fin'],
    orden: json['orden'] ?? 0,
  );
}