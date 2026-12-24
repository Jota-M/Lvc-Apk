double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _toIntN(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

int _toInt(dynamic v) => _toIntN(v) ?? 0;

/// Estado calculado por el backend (no viene de una columna, se deriva
/// de fechas y calificación). Ver comentario de EstudianteTareasController.
enum EstadoTarea { pendiente, entregado, atrasado, ausente }

EstadoTarea _parseEstado(String? v) {
  switch (v) {
    case 'entregado':
      return EstadoTarea.entregado;
    case 'atrasado':
      return EstadoTarea.atrasado;
    case 'ausente':
      return EstadoTarea.ausente;
    default:
      return EstadoTarea.pendiente;
  }
}

/// Una tarea/evaluación con su estado de entrega.
/// GET /estudianted/tareas
class TareaEstudiante {
  final int evaluacionId;
  final String evaluacionNombre;
  final String? tipo;
  final String? descripcion;
  final String? instrucciones;
  final String? fotoUrl;
  final String? pdfUrl;
  final String? fechaEvaluacion;
  final String? fechaLimite;
  final double puntajeMaximo;
  final double? pesoEnDimension;
  final String? publicadoEn;

  final String dimensionNombre;
  final String dimensionCodigo;
  final String? dimensionColor;
  final double? porcentajePonderacion;

  final String materiaNombre;
  final String materiaCodigo;
  final String? materiaColor;

  final String periodoNombre;
  final int periodoEvaluacionId;

  final double? puntajeObtenido;
  final bool estaAusente;
  final String? observacionDocente;
  final double? notaSobre100;

  final EstadoTarea estadoCalculado;
  final int? diasRestantes;

  final String? modalidad;
  final int? duracionMinutos;
  final String? fechaHoraInicio;
  final String? fechaHoraFin;
  final int? intentosPermitidos;

  bool get esVirtual => modalidad == 'virtual' || tipo == 'examen_virtual';

  TareaEstudiante({
    required this.evaluacionId,
    required this.evaluacionNombre,
    this.tipo,
    this.descripcion,
    this.instrucciones,
    this.fotoUrl,
    this.pdfUrl,
    this.fechaEvaluacion,
    this.fechaLimite,
    required this.puntajeMaximo,
    this.pesoEnDimension,
    this.publicadoEn,
    required this.dimensionNombre,
    required this.dimensionCodigo,
    this.dimensionColor,
    this.porcentajePonderacion,
    required this.materiaNombre,
    required this.materiaCodigo,
    this.materiaColor,
    required this.periodoNombre,
    required this.periodoEvaluacionId,
    this.puntajeObtenido,
    required this.estaAusente,
    this.observacionDocente,
    this.notaSobre100,
    required this.estadoCalculado,
    this.diasRestantes,
    this.modalidad,
    this.duracionMinutos,
    this.fechaHoraInicio,
    this.fechaHoraFin,
    this.intentosPermitidos,
  });

  factory TareaEstudiante.fromJson(Map<String, dynamic> json) => TareaEstudiante(
    evaluacionId: json['evaluacion_id'],
    evaluacionNombre: json['evaluacion_nombre'] ?? '',
    tipo: json['tipo'],
    descripcion: json['descripcion'],
    instrucciones: json['instrucciones'],
    fotoUrl: json['foto_url'],
    pdfUrl: json['pdf_url'],
    fechaEvaluacion: json['fecha_evaluacion'],
    fechaLimite: json['fecha_limite'],
    puntajeMaximo: _toDouble(json['puntaje_maximo']) ?? 0,
    pesoEnDimension: _toDouble(json['peso_en_dimension']),
    publicadoEn: json['publicado_en'],
    dimensionNombre: json['dimension_nombre'] ?? '',
    dimensionCodigo: json['dimension_codigo'] ?? '',
    dimensionColor: json['dimension_color'],
    porcentajePonderacion: _toDouble(json['porcentaje_ponderacion']),
    materiaNombre: json['materia_nombre'] ?? '',
    materiaCodigo: json['materia_codigo'] ?? '',
    materiaColor: json['materia_color'],
    periodoNombre: json['periodo_nombre'] ?? '',
    periodoEvaluacionId: json['periodo_evaluacion_id'],
    puntajeObtenido: _toDouble(json['puntaje_obtenido']),
    estaAusente: json['esta_ausente'] ?? false,
    observacionDocente: json['observacion_docente'],
    notaSobre100: _toDouble(json['nota_sobre_100']),
    estadoCalculado: _parseEstado(json['estado_calculado']),
    diasRestantes: _toIntN(json['dias_restantes']),
    modalidad: json['modalidad'],
    duracionMinutos: _toIntN(json['duracion_minutos']),
    fechaHoraInicio: json['fecha_hora_inicio'],
    fechaHoraFin: json['fecha_hora_fin'],
    intentosPermitidos: _toIntN(json['intentos_permitidos']),
  );
}

/// Contadores agregados por estado.
class ResumenTareas {
  final int total;
  final int entregados;
  final int pendientes;
  final int atrasados;
  final int ausentes;

  ResumenTareas({
    required this.total,
    required this.entregados,
    required this.pendientes,
    required this.atrasados,
    required this.ausentes,
  });

  factory ResumenTareas.fromJson(Map<String, dynamic> json) => ResumenTareas(
    total: _toInt(json['total']),
    entregados: _toInt(json['entregados']),
    pendientes: _toInt(json['pendientes']),
    atrasados: _toInt(json['atrasados']),
    ausentes: _toInt(json['ausentes']),
  );

  factory ResumenTareas.vacio() =>
      ResumenTareas(total: 0, entregados: 0, pendientes: 0, atrasados: 0, ausentes: 0);
}

/// Respuesta completa de GET /estudianted/tareas
class TareasResponse {
  final List<TareaEstudiante> tareas;
  final ResumenTareas resumen;

  TareasResponse({required this.tareas, required this.resumen});

  factory TareasResponse.fromJson(Map<String, dynamic> json) => TareasResponse(
    tareas: (json['tareas'] as List? ?? [])
        .map((e) => TareaEstudiante.fromJson(e as Map<String, dynamic>))
        .toList(),
    resumen: json['resumen'] == null
        ? ResumenTareas.vacio()
        : ResumenTareas.fromJson(json['resumen'] as Map<String, dynamic>),
  );
}