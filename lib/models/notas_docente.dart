// models/notas_docente.dart
//
// Modelos del módulo de notas/calificaciones para docente. Mismo criterio
// que asistencia_docente.dart: todos los campos numéricos usan _int/_double
// porque el backend expone varios COUNT() (bigint → String vía node-pg).

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

double? _doubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

double _double(dynamic v, [double def = 0]) => _doubleOrNull(v) ?? def;

/// Las 4 dimensiones del modelo boliviano: Ser, Saber, Hacer, Autoevaluación.
enum CodigoDimension { ser, sab, hac, aut }

extension CodigoDimensionX on CodigoDimension {
  String get valor {
    switch (this) {
      case CodigoDimension.ser:
        return 'SER';
      case CodigoDimension.sab:
        return 'SAB';
      case CodigoDimension.hac:
        return 'HAC';
      case CodigoDimension.aut:
        return 'AUT';
    }
  }

  static CodigoDimension? fromString(String? v) {
    switch (v) {
      case 'SER':
        return CodigoDimension.ser;
      case 'SAB':
        return CodigoDimension.sab;
      case 'HAC':
        return CodigoDimension.hac;
      case 'AUT':
        return CodigoDimension.aut;
      default:
        return null;
    }
  }
}

/// Tipos de evaluación permitidos — el subset válido depende de la dimensión
/// (ver [tiposPorDimension]), igual que en TIPOS_POR_DIMENSION de la web.
enum TipoEvaluacion { examen, practica, tarea, proyecto, participacion, exposicion, trabajoGrupal }

extension TipoEvaluacionX on TipoEvaluacion {
  String get valor {
    switch (this) {
      case TipoEvaluacion.examen:
        return 'examen';
      case TipoEvaluacion.practica:
        return 'practica';
      case TipoEvaluacion.tarea:
        return 'tarea';
      case TipoEvaluacion.proyecto:
        return 'proyecto';
      case TipoEvaluacion.participacion:
        return 'participacion';
      case TipoEvaluacion.exposicion:
        return 'exposicion';
      case TipoEvaluacion.trabajoGrupal:
        return 'trabajo_grupal';
    }
  }

  String get label {
    switch (this) {
      case TipoEvaluacion.examen:
        return '📝 Examen';
      case TipoEvaluacion.practica:
        return '🔬 Práctica';
      case TipoEvaluacion.tarea:
        return '📚 Tarea';
      case TipoEvaluacion.proyecto:
        return '🎯 Proyecto';
      case TipoEvaluacion.participacion:
        return '🙋 Participación';
      case TipoEvaluacion.exposicion:
        return '🎤 Exposición';
      case TipoEvaluacion.trabajoGrupal:
        return '👥 Trabajo grupal';
    }
  }

  static TipoEvaluacion? fromString(String? v) {
    switch (v) {
      case 'examen':
        return TipoEvaluacion.examen;
      case 'practica':
        return TipoEvaluacion.practica;
      case 'tarea':
        return TipoEvaluacion.tarea;
      case 'proyecto':
        return TipoEvaluacion.proyecto;
      case 'participacion':
        return TipoEvaluacion.participacion;
      case 'exposicion':
        return TipoEvaluacion.exposicion;
      case 'trabajo_grupal':
        return TipoEvaluacion.trabajoGrupal;
      default:
        return null;
    }
  }
}

/// Config visual + reglas de negocio por dimensión — mismo contenido que
/// DIMENSIONES_CONFIG / TIPOS_POR_DIMENSION en notasTypes.ts.
class DimensionConfig {
  final String label;
  final int colorHex;
  final int porcentaje;
  final String descripcion;
  final List<TipoEvaluacion> tiposPermitidos;

  const DimensionConfig({
    required this.label,
    required this.colorHex,
    required this.porcentaje,
    required this.descripcion,
    required this.tiposPermitidos,
  });
}

const Map<CodigoDimension, DimensionConfig> dimensionesConfig = {
  CodigoDimension.ser: DimensionConfig(
    label: 'Ser',
    colorHex: 0xFF10B981,
    porcentaje: 10,
    descripcion: 'Valores y actitudes',
    tiposPermitidos: [TipoEvaluacion.participacion, TipoEvaluacion.trabajoGrupal],
  ),
  CodigoDimension.sab: DimensionConfig(
    label: 'Saber',
    colorHex: 0xFF3B82F6,
    porcentaje: 40,
    descripcion: 'Conocimientos y teoría',
    tiposPermitidos: [
      TipoEvaluacion.examen,
      TipoEvaluacion.practica,
      TipoEvaluacion.tarea,
      TipoEvaluacion.proyecto,
      TipoEvaluacion.exposicion,
    ],
  ),
  CodigoDimension.hac: DimensionConfig(
    label: 'Hacer',
    colorHex: 0xFFF59E0B,
    porcentaje: 45,
    descripcion: 'Prácticas y habilidades',
    tiposPermitidos: [
      TipoEvaluacion.proyecto,
      TipoEvaluacion.practica,
      TipoEvaluacion.exposicion,
      TipoEvaluacion.trabajoGrupal,
    ],
  ),
  CodigoDimension.aut: DimensionConfig(
    label: 'Autoevaluación',
    colorHex: 0xFF8B5CF6,
    porcentaje: 5,
    descripcion: 'Autoevaluación del aprendizaje',
    tiposPermitidos: [],
  ),
};

/// Dimensión tal como llega de GET /notas/dimensiones (para mapear
/// dimension_evaluacion_id, que es lo que exige el backend al crear).
class DimensionEvaluacion {
  final int id;
  final String nombre;
  final CodigoDimension codigo;
  final int porcentajePonderacion;
  final int orden;

  DimensionEvaluacion({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.porcentajePonderacion,
    required this.orden,
  });

  factory DimensionEvaluacion.fromJson(Map<String, dynamic> j) => DimensionEvaluacion(
    id: _int(j['id']),
    nombre: j['nombre'] ?? '',
    codigo: CodigoDimensionX.fromString(j['codigo']) ?? CodigoDimension.sab,
    porcentajePonderacion: _int(j['porcentaje_ponderacion']),
    orden: _int(j['orden']),
  );
}

/// Item de GET /notas/mis-materias
class MateriaDocenteNotas {
  final int asignacionId;
  final bool esTitular;
  final int materiaId;
  final String materiaNombre;
  final String materiaCodigo;
  final String? materiaColor;
  final int gradoId;
  final int gradoMateriaId;
  final String gradoNombre;
  final String nivelNombre;
  final int paraleloId;
  final String paraleloNombre;
  final String turnoNombre;
  final int periodoAcademicoId;
  final String periodoNombre;
  final int? periodoEvaluacionId;
  final String? trimestreNombre;
  final int totalEstudiantes;
  final int totalEvaluaciones;
  final int evaluacionesSer;
  final int evaluacionesSaber;
  final int evaluacionesHacer;
  final int calificacionesRegistradas;
  final int estudiantesConNotaFinal;
  final int aprobados;
  final int reprobados;

  MateriaDocenteNotas({
    required this.asignacionId,
    required this.esTitular,
    required this.materiaId,
    required this.materiaNombre,
    required this.materiaCodigo,
    this.materiaColor,
    required this.gradoId,
    required this.gradoMateriaId,
    required this.gradoNombre,
    required this.nivelNombre,
    required this.paraleloId,
    required this.paraleloNombre,
    required this.turnoNombre,
    required this.periodoAcademicoId,
    required this.periodoNombre,
    this.periodoEvaluacionId,
    this.trimestreNombre,
    required this.totalEstudiantes,
    required this.totalEvaluaciones,
    required this.evaluacionesSer,
    required this.evaluacionesSaber,
    required this.evaluacionesHacer,
    required this.calificacionesRegistradas,
    required this.estudiantesConNotaFinal,
    required this.aprobados,
    required this.reprobados,
  });

  factory MateriaDocenteNotas.fromJson(Map<String, dynamic> j) => MateriaDocenteNotas(
    asignacionId: _int(j['asignacion_id']),
    esTitular: j['es_titular'] ?? false,
    materiaId: _int(j['materia_id']),
    materiaNombre: j['materia_nombre'] ?? '',
    materiaCodigo: j['materia_codigo'] ?? '',
    materiaColor: j['materia_color'],
    gradoId: _int(j['grado_id']),
    gradoMateriaId: _int(j['grado_materia_id']),
    gradoNombre: j['grado_nombre'] ?? '',
    nivelNombre: j['nivel_nombre'] ?? '',
    paraleloId: _int(j['paralelo_id']),
    paraleloNombre: j['paralelo_nombre'] ?? '',
    turnoNombre: j['turno_nombre'] ?? '',
    periodoAcademicoId: _int(j['periodo_academico_id']),
    periodoNombre: j['periodo_nombre'] ?? '',
    periodoEvaluacionId: j['periodo_evaluacion_id'] == null ? null : _int(j['periodo_evaluacion_id']),
    trimestreNombre: j['trimestre_nombre'],
    totalEstudiantes: _int(j['total_estudiantes']),
    totalEvaluaciones: _int(j['total_evaluaciones']),
    evaluacionesSer: _int(j['evaluaciones_ser']),
    evaluacionesSaber: _int(j['evaluaciones_saber']),
    evaluacionesHacer: _int(j['evaluaciones_hacer']),
    calificacionesRegistradas: _int(j['calificaciones_registradas']),
    estudiantesConNotaFinal: _int(j['estudiantes_con_nota_final']),
    aprobados: _int(j['aprobados']),
    reprobados: _int(j['reprobados']),
  );
}

/// Evaluación (examen, tarea, etc.) — GET/POST /notas/evaluaciones
class Evaluacion {
  final int id;
  final int asignacionDocenteId;
  final int dimensionEvaluacionId;
  final int periodoEvaluacionId;
  final String nombre;
  final TipoEvaluacion? tipo;
  final String? descripcion;
  final String? instrucciones;
  final String? fecha;
  final String? fechaLimite;
  final int? temaId;
  final double puntajeMaximo;
  final double pesoEnDimension;
  final bool visibleParaPadres;
  final bool activo;
  final String? dimensionNombre;
  final CodigoDimension? dimensionCodigo;
  final String? fotoUrl;
  final String? pdfUrl;

  Evaluacion({
    required this.id,
    required this.asignacionDocenteId,
    required this.dimensionEvaluacionId,
    required this.periodoEvaluacionId,
    required this.nombre,
    this.tipo,
    this.descripcion,
    this.instrucciones,
    this.fecha,
    this.fechaLimite,
    this.temaId,
    required this.puntajeMaximo,
    required this.pesoEnDimension,
    required this.visibleParaPadres,
    required this.activo,
    this.dimensionNombre,
    this.dimensionCodigo,
    this.fotoUrl,
    this.pdfUrl,
  });

  factory Evaluacion.fromJson(Map<String, dynamic> j) => Evaluacion(
    id: _int(j['id']),
    asignacionDocenteId: _int(j['asignacion_docente_id']),
    dimensionEvaluacionId: _int(j['dimension_evaluacion_id']),
    periodoEvaluacionId: _int(j['periodo_evaluacion_id']),
    nombre: j['nombre'] ?? '',
    tipo: TipoEvaluacionX.fromString(j['tipo']),
    descripcion: j['descripcion'],
    instrucciones: j['instrucciones'],
    fecha: j['fecha'],
    fechaLimite: j['fecha_limite'],
    temaId: j['tema_id'] == null ? null : _int(j['tema_id']),
    puntajeMaximo: _double(j['puntaje_maximo'], 100),
    pesoEnDimension: _double(j['peso_en_dimension'], 1),
    visibleParaPadres: j['visible_para_padres'] ?? false,
    activo: j['activo'] ?? true,
    dimensionNombre: j['dimension_nombre'],
    dimensionCodigo: CodigoDimensionX.fromString(j['dimension_codigo']),
    fotoUrl: j['foto_url'],
    pdfUrl: j['pdf_url'],
  );
}

/// Fila de GET /notas/calificaciones/evaluacion/:id — puede no tener nota aún.
class CalificacionEstudiante {
  final int matriculaId;
  final String estudianteCodigo;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String? estudianteFoto;
  final int? id; // id de la calificación, si ya existe
  final double? puntajeObtenido;
  final bool estaAusente;
  final String? observacion;

  CalificacionEstudiante({
    required this.matriculaId,
    required this.estudianteCodigo,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    this.estudianteFoto,
    this.id,
    this.puntajeObtenido,
    this.estaAusente = false,
    this.observacion,
  });

  String get nombreCompleto => '$estudianteApellidos, $estudianteNombres';
  String get iniciales =>
      '${estudianteNombres.isNotEmpty ? estudianteNombres[0] : ''}${estudianteApellidos.isNotEmpty ? estudianteApellidos[0] : ''}';

  factory CalificacionEstudiante.fromJson(Map<String, dynamic> j) => CalificacionEstudiante(
    matriculaId: _int(j['matricula_id']),
    estudianteCodigo: j['estudiante_codigo'] ?? '',
    estudianteNombres: j['estudiante_nombres'] ?? '',
    estudianteApellidos: j['estudiante_apellidos'] ?? '',
    estudianteFoto: j['estudiante_foto'],
    id: j['id'] == null ? null : _int(j['id']),
    puntajeObtenido: _doubleOrNull(j['puntaje_obtenido']),
    estaAusente: j['esta_ausente'] ?? false,
    observacion: j['observacion'],
  );
}

/// Item que se envía en POST /notas/calificaciones/masivo
class RegistroCalificacionItem {
  final int matriculaId;
  final double puntajeObtenido;
  final bool estaAusente;
  final String? observacion;

  RegistroCalificacionItem({
    required this.matriculaId,
    required this.puntajeObtenido,
    this.estaAusente = false,
    this.observacion,
  });

  Map<String, dynamic> toJson() => {
    'matricula_id': matriculaId,
    'puntaje_obtenido': puntajeObtenido,
    'esta_ausente': estaAusente,
    if (observacion != null) 'observacion': observacion,
  };
}

/// Criterio individual de una rúbrica de evaluación.
/// Simplificado respecto a la web: no incluye los 4 niveles de desempeño
/// (excelente/bueno/básico/insuficiente), solo criterio + puntaje — cubre
/// el caso de uso principal (definir cómo se reparten los puntos).
class CriterioRubrica {
  final String criterio;
  final double puntosPosibles;

  CriterioRubrica({required this.criterio, required this.puntosPosibles});

  Map<String, dynamic> toJson(int orden) => {
    'orden': orden,
    'criterio': criterio,
    'puntos_posibles': puntosPosibles,
  };
}

/// Tema del temario — usado para poblar el selector "Vincular a tema"
/// al crear una evaluación (GET /notas/temario/:grado_materia_id).
class TemaTemario {
  final int temaId;
  final String temaTitulo;
  final int unidadId;
  final String unidadTitulo;
  final int numeroUnidad;

  TemaTemario({
    required this.temaId,
    required this.temaTitulo,
    required this.unidadId,
    required this.unidadTitulo,
    required this.numeroUnidad,
  });

  factory TemaTemario.fromJson(Map<String, dynamic> j) => TemaTemario(
    temaId: _int(j['tema_id'] ?? j['id']),
    temaTitulo: j['tema_titulo'] ?? j['titulo'] ?? '',
    unidadId: _int(j['unidad_id']),
    unidadTitulo: j['unidad_titulo'] ?? '',
    numeroUnidad: _int(j['numero_unidad']),
  );
}

/// Grupo de temas por unidad — para armar el selector agrupado igual que
/// en la web (unidad → sus temas).
class UnidadConTemas {
  final int unidadId;
  final String titulo;
  final int numero;
  final List<TemaTemario> temas;

  UnidadConTemas({required this.unidadId, required this.titulo, required this.numero, required this.temas});

  static List<UnidadConTemas> agrupar(List<TemaTemario> temas) {
    final map = <int, UnidadConTemas>{};
    for (final t in temas) {
      map.putIfAbsent(
        t.unidadId,
            () => UnidadConTemas(unidadId: t.unidadId, titulo: t.unidadTitulo, numero: t.numeroUnidad, temas: []),
      );
      map[t.unidadId]!.temas.add(t);
    }
    final lista = map.values.toList()..sort((a, b) => a.numero.compareTo(b.numero));
    return lista;
  }
}

/// Preguntas fijas de autoreflexión — mismo set que PREGUNTAS_AUTOEVALUACION
/// en notasTypes.ts. El estudiante las responde desde su app; el docente
/// solo aprueba la reflexión, así que la evaluación de tipo AUT no necesita
/// puntaje/rúbrica/tema.
const List<String> preguntasAutoevaluacion = [
  '¿Qué aprendí en este período?',
  '¿Qué dificultades tuve y cómo las resolví?',
  '¿En qué puedo mejorar?',
  '¿Cómo calificarías tu propio esfuerzo y dedicación?',
];