double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// Card-resumen de una materia del estudiante.
/// GET /estudianted/mis-materias — trae en un solo request: docente,
/// progreso de temas, nota final del trimestre y asistencia agregada.
class MateriaResumen {
  final int asignacionDocenteId;
  final int gradoMateriaId;
  final int materiaId;
  final String materiaCodigo;
  final String materiaNombre;
  final String? materiaDescripcion;
  final int? horasSemanales;
  final String? materiaColor;
  final String? areaConocimiento;

  final int docenteId;
  final String docenteNombres;
  final String docenteApellidos;
  final String? docenteFoto;
  final String? docenteEmail;

  final int? periodoEvaluacionId;
  final String? trimestreNombre;
  final int? trimestreOrden;

  final int totalMateriales;
  final int totalTemas;
  final int temasCompletados;
  final double progresoPromedio;

  final double? notaFinal;
  final bool? aprobado;
  final String? estadoNota;

  final int asistenciasPresentes;
  final int asistenciasAusentes;
  final int asistenciasTotal;

  MateriaResumen({
    required this.asignacionDocenteId,
    required this.gradoMateriaId,
    required this.materiaId,
    required this.materiaCodigo,
    required this.materiaNombre,
    this.materiaDescripcion,
    this.horasSemanales,
    this.materiaColor,
    this.areaConocimiento,
    required this.docenteId,
    required this.docenteNombres,
    required this.docenteApellidos,
    this.docenteFoto,
    this.docenteEmail,
    this.periodoEvaluacionId,
    this.trimestreNombre,
    this.trimestreOrden,
    required this.totalMateriales,
    required this.totalTemas,
    required this.temasCompletados,
    required this.progresoPromedio,
    this.notaFinal,
    this.aprobado,
    this.estadoNota,
    required this.asistenciasPresentes,
    required this.asistenciasAusentes,
    required this.asistenciasTotal,
  });

  String get docenteNombreCompleto => '$docenteNombres $docenteApellidos'.trim();

  /// % de asistencia calculado en el cliente (presentes / total).
  double get porcentajeAsistencia =>
      asistenciasTotal == 0 ? 0 : (asistenciasPresentes / asistenciasTotal) * 100;

  factory MateriaResumen.fromJson(Map<String, dynamic> json) => MateriaResumen(
    asignacionDocenteId: json['asignacion_docente_id'],
    gradoMateriaId: json['grado_materia_id'],
    materiaId: json['materia_id'],
    materiaCodigo: json['materia_codigo'] ?? '',
    materiaNombre: json['materia_nombre'] ?? '',
    materiaDescripcion: json['materia_descripcion'],
    horasSemanales: json['horas_semanales'] == null ? null : _toInt(json['horas_semanales']),
    materiaColor: json['materia_color'],
    areaConocimiento: json['area_conocimiento'],
    docenteId: json['docente_id'],
    docenteNombres: json['docente_nombres'] ?? '',
    docenteApellidos: json['docente_apellidos'] ?? '',
    docenteFoto: json['docente_foto'],
    docenteEmail: json['docente_email'],
    periodoEvaluacionId: json['periodo_evaluacion_id'],
    trimestreNombre: json['trimestre_nombre'],
    trimestreOrden: json['trimestre_orden'],
    totalMateriales: _toInt(json['total_materiales']),
    totalTemas: _toInt(json['total_temas']),
    temasCompletados: _toInt(json['temas_completados']),
    progresoPromedio: _toDouble(json['progreso_promedio']) ?? 0,
    notaFinal: _toDouble(json['nota_final']),
    aprobado: json['aprobado'],
    estadoNota: json['estado_nota'],
    asistenciasPresentes: _toInt(json['asistencias_presentes']),
    asistenciasAusentes: _toInt(json['asistencias_ausentes']),
    asistenciasTotal: _toInt(json['asistencias_total']),
  );
}