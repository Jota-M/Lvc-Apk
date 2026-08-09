/// Postgres devuelve columnas NUMERIC como String (para no perder
/// precisión decimal), así que hay que parsear en vez de castear.
double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// Una dimensión (Ser/Saber/Hacer/Autoevaluación) con su promedio
/// para una materia en un período. Ver NotaDimension en notasTypes.ts.
class NotaDimension {
  final int dimensionEvaluacionId;
  final String dimensionNombre;
  final String dimensionCodigo; // SER | SAB | HAC | AUT
  final String? dimensionColor;
  final double? notaPromedio;
  final int totalEvaluaciones;
  final double? porcentajePonderacion;

  NotaDimension({
    required this.dimensionEvaluacionId,
    required this.dimensionNombre,
    required this.dimensionCodigo,
    this.dimensionColor,
    this.notaPromedio,
    required this.totalEvaluaciones,
    this.porcentajePonderacion,
  });

  factory NotaDimension.fromJson(Map<String, dynamic> json) => NotaDimension(
    dimensionEvaluacionId: json['dimension_evaluacion_id'],
    dimensionNombre: json['dimension_nombre'] ?? '',
    dimensionCodigo: json['dimension_codigo'] ?? '',
    dimensionColor: json['dimension_color'],
    notaPromedio: _toDouble(json['nota_promedio']),
    totalEvaluaciones: json['total_evaluaciones'] ?? 0,
    porcentajePonderacion: _toDouble(json['porcentaje_ponderacion']),
  );
}

/// Una evaluación individual con la calificación del estudiante
/// (si ya fue registrada). Solo evaluaciones visible_para_padres = true.
class EvaluacionNota {
  final int id;
  final String evaluacionNombre;
  final String? tipo;
  final String? fecha;
  final double puntajeMaximo;
  final double? pesoEnDimension;
  final String? descripcion;
  final String? instrucciones;
  final String? fechaLimite;
  final String? fotoUrl;
  final String? pdfUrl;
  final String dimensionNombre;
  final String dimensionCodigo;
  final String? dimensionColor;
  final double? puntajeObtenido;
  final bool estaAusente;
  final String? observacion;
  final double? notaSobre100;

  EvaluacionNota({
    required this.id,
    required this.evaluacionNombre,
    this.tipo,
    this.fecha,
    required this.puntajeMaximo,
    this.pesoEnDimension,
    this.descripcion,
    this.instrucciones,
    this.fechaLimite,
    this.fotoUrl,
    this.pdfUrl,
    required this.dimensionNombre,
    required this.dimensionCodigo,
    this.dimensionColor,
    this.puntajeObtenido,
    required this.estaAusente,
    this.observacion,
    this.notaSobre100,
  });

  factory EvaluacionNota.fromJson(Map<String, dynamic> json) => EvaluacionNota(
    id: json['id'],
    evaluacionNombre: json['evaluacion_nombre'] ?? '',
    tipo: json['tipo'],
    fecha: json['fecha'],
    puntajeMaximo: _toDouble(json['puntaje_maximo']) ?? 0,
    pesoEnDimension: _toDouble(json['peso_en_dimension']),
    descripcion: json['descripcion'],
    instrucciones: json['instrucciones'],
    fechaLimite: json['fecha_limite'],
    fotoUrl: json['foto_url'],
    pdfUrl: json['pdf_url'],
    dimensionNombre: json['dimension_nombre'] ?? '',
    dimensionCodigo: json['dimension_codigo'] ?? '',
    dimensionColor: json['dimension_color'],
    puntajeObtenido: _toDouble(json['puntaje_obtenido']),
    estaAusente: json['esta_ausente'] ?? false,
    observacion: json['observacion'],
    notaSobre100: _toDouble(json['nota_sobre_100']),
  );
}

/// Nota final del período para una materia (calificacion_periodo).
class NotaFinalPeriodo {
  final double? notaFinal;
  final bool? aprobado;
  final String? estado;

  NotaFinalPeriodo({this.notaFinal, this.aprobado, this.estado});

  factory NotaFinalPeriodo.fromJson(Map<String, dynamic> json) => NotaFinalPeriodo(
    notaFinal: _toDouble(json['nota_final']),
    aprobado: json['aprobado'],
    estado: json['estado'],
  );
}

/// Respuesta completa de GET /estudianted/notas/:grado_materia_id/:periodo_evaluacion_id
class NotasPorMateria {
  final List<NotaDimension> dimensiones;
  final List<EvaluacionNota> evaluaciones;
  final NotaFinalPeriodo? notaFinal;

  NotasPorMateria({
    required this.dimensiones,
    required this.evaluaciones,
    this.notaFinal,
  });

  factory NotasPorMateria.fromJson(Map<String, dynamic> json) => NotasPorMateria(
    dimensiones: (json['dimensiones'] as List? ?? [])
        .map((e) => NotaDimension.fromJson(e as Map<String, dynamic>))
        .toList(),
    evaluaciones: (json['evaluaciones'] as List? ?? [])
        .map((e) => EvaluacionNota.fromJson(e as Map<String, dynamic>))
        .toList(),
    notaFinal: json['nota_final'] == null
        ? null
        : NotaFinalPeriodo.fromJson(json['nota_final'] as Map<String, dynamic>),
  );

  factory NotasPorMateria.vacio() =>
      NotasPorMateria(dimensiones: [], evaluaciones: [], notaFinal: null);
}