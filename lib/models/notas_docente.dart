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
enum TipoEvaluacion {
  examen,
  practica,
  tarea,
  proyecto,
  participacion,
  exposicion,
  trabajoGrupal,
}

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
    tiposPermitidos: [
      TipoEvaluacion.participacion,
      TipoEvaluacion.trabajoGrupal,
    ],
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
    tiposPermitidos: [TipoEvaluacion.examen, TipoEvaluacion.tarea],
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

  factory DimensionEvaluacion.fromJson(Map<String, dynamic> j) =>
      DimensionEvaluacion(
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
  final String? modalidadEvaluacion;

  bool get esInicial =>
      modalidadEvaluacion == 'cualitativa' ||
      nivelNombre.toLowerCase().contains('inicial');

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
    this.modalidadEvaluacion,
  });

  factory MateriaDocenteNotas.fromJson(Map<String, dynamic> j) =>
      MateriaDocenteNotas(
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
        periodoEvaluacionId: j['periodo_evaluacion_id'] == null
            ? null
            : _int(j['periodo_evaluacion_id']),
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
        modalidadEvaluacion: j['modalidad_evaluacion']?.toString(),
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
  final bool esVirtual;
  final int? duracionMinutos;
  final bool permiteEntregaArchivo;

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
    this.esVirtual = false,
    this.duracionMinutos,
    this.permiteEntregaArchivo = false,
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
    esVirtual: j['es_virtual'] == true || j['tipo'] == 'examen',
    duracionMinutos: j['duracion_minutos'] == null
        ? null
        : _int(j['duracion_minutos']),
    permiteEntregaArchivo: j['permite_entrega_archivo'] == true,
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

  factory CalificacionEstudiante.fromJson(Map<String, dynamic> j) =>
      CalificacionEstudiante(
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

  UnidadConTemas({
    required this.unidadId,
    required this.titulo,
    required this.numero,
    required this.temas,
  });

  static List<UnidadConTemas> agrupar(List<TemaTemario> temas) {
    final map = <int, UnidadConTemas>{};
    for (final t in temas) {
      map.putIfAbsent(
        t.unidadId,
        () => UnidadConTemas(
          unidadId: t.unidadId,
          titulo: t.unidadTitulo,
          numero: t.numeroUnidad,
          temas: [],
        ),
      );
      map[t.unidadId]!.temas.add(t);
    }
    final lista = map.values.toList()
      ..sort((a, b) => a.numero.compareTo(b.numero));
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

const String autoevaluacionPreguntasHeader = 'Preguntas de autoevaluación:';

const List<String> preguntasAutoevaluacionEstudianteDefault = [
  '¿Qué aprendí en esta materia durante este trimestre?',
  '¿Cuáles fueron mis mayores dificultades y cómo logré superarlas?',
  '¿Qué metas o compromisos asumo para el próximo período?',
];

String codificarPreguntasAutoevaluacion(List<String> preguntas) {
  final limpias = preguntas
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();
  if (limpias.isEmpty) return '';
  final buffer = StringBuffer(autoevaluacionPreguntasHeader);
  for (var i = 0; i < limpias.length; i++) {
    buffer.write('\n${i + 1}. ${limpias[i]}');
  }
  return buffer.toString();
}

bool esInstruccionPreguntasAutoevaluacion(String? instrucciones) {
  if (instrucciones == null) return false;
  return instrucciones.trim().startsWith(autoevaluacionPreguntasHeader);
}

List<String> extraerPreguntasAutoevaluacion(String? instrucciones) {
  if (!esInstruccionPreguntasAutoevaluacion(instrucciones)) {
    return preguntasAutoevaluacionEstudianteDefault;
  }
  final lineas = instrucciones!.trim().split('\n').skip(1);
  final prefijo = RegExp(r'^\s*\d+\.\s*');
  final resultado = <String>[];
  for (final linea in lineas) {
    final texto = linea.replaceFirst(prefijo, '').trim();
    if (texto.isNotEmpty) {
      resultado.add(texto);
    }
  }
  return resultado.isEmpty
      ? preguntasAutoevaluacionEstudianteDefault
      : resultado;
}

/// Fila consolidada de un estudiante para la pestaña General (3 Trimestres)
class EstudianteConsolidadoNota {
  final int matriculaId;
  final String codigo;
  final String nombreCompleto;
  final double? t1;
  final double? t2;
  final double? t3;
  final double? promedioFinal;
  final bool? aprobado;

  EstudianteConsolidadoNota({
    required this.matriculaId,
    required this.codigo,
    required this.nombreCompleto,
    this.t1,
    this.t2,
    this.t3,
    this.promedioFinal,
    this.aprobado,
  });
}

/// Entrega de tarea/práctica subida por un estudiante por plataforma
class EstudianteEntregaItem {
  final int matriculaId;
  final int? estudianteId;
  final String nombres;
  final String apellidos;
  final String? codigoEstudiante;
  final String? fotoPerfilUrl;
  final String? archivoUrl;
  final String? archivoNombre;
  final int? archivoTamano;
  final List<ArchivoAdjuntoEntrega> archivos;
  final String? comentarioEstudiante;
  final String? fechaEntrega;
  final bool calificado;
  final double? puntajeObtenido;
  final bool estaAusente;
  final String? observacionDocente;

  EstudianteEntregaItem({
    required this.matriculaId,
    this.estudianteId,
    required this.nombres,
    required this.apellidos,
    this.codigoEstudiante,
    this.fotoPerfilUrl,
    this.archivoUrl,
    this.archivoNombre,
    this.archivoTamano,
    this.archivos = const [],
    this.comentarioEstudiante,
    this.fechaEntrega,
    this.calificado = false,
    this.puntajeObtenido,
    this.estaAusente = false,
    this.observacionDocente,
  });

  String get nombreCompleto => '$nombres $apellidos'.trim();
  bool get tieneEntrega => archivoUrl != null || archivos.isNotEmpty;

  factory EstudianteEntregaItem.fromJson(Map<String, dynamic> j) {
    final archivosRaw = (j['archivos'] as List?) ?? [];
    return EstudianteEntregaItem(
      matriculaId: _int(j['matricula_id']),
      estudianteId: j['estudiante_id'] == null
          ? null
          : _int(j['estudiante_id']),
      nombres: j['nombres'] ?? j['estudiante_nombres'] ?? '',
      apellidos: j['apellidos'] ?? j['estudiante_apellidos'] ?? '',
      codigoEstudiante: j['codigo_estudiante'] ?? j['estudiante_codigo'],
      fotoPerfilUrl: j['foto_perfil_url'] ?? j['estudiante_foto'],
      archivoUrl: j['archivo_url'],
      archivoNombre: j['archivo_nombre'],
      archivoTamano: j['archivo_tamano'] == null
          ? null
          : _int(j['archivo_tamano']),
      archivos: archivosRaw
          .map((a) => ArchivoAdjuntoEntrega.fromJson(a as Map<String, dynamic>))
          .toList(),
      comentarioEstudiante: j['comentario_estudiante'] ?? j['comentario'],
      fechaEntrega: j['fecha_entrega'] ?? j['fecha_envio'],
      calificado: j['calificado'] == true || j['puntaje_obtenido'] != null,
      puntajeObtenido: _doubleOrNull(j['puntaje_obtenido']),
      estaAusente: j['esta_ausente'] == true,
      observacionDocente: j['observacion_docente'] ?? j['observacion'],
    );
  }
}

/// Archivo adjunto dentro de una entrega
class ArchivoAdjuntoEntrega {
  final String url;
  final String? nombre;
  final int? tamano;
  final String? tipo;

  ArchivoAdjuntoEntrega({
    required this.url,
    this.nombre,
    this.tamano,
    this.tipo,
  });

  bool get esImagen {
    final u = url.toLowerCase();
    final n = (nombre ?? '').toLowerCase();
    return u.endsWith('.png') ||
        u.endsWith('.jpg') ||
        u.endsWith('.jpeg') ||
        u.endsWith('.webp') ||
        u.contains('image/') ||
        n.endsWith('.png') ||
        n.endsWith('.jpg') ||
        n.endsWith('.jpeg');
  }

  bool get esPdf {
    final u = url.toLowerCase();
    final n = (nombre ?? '').toLowerCase();
    return u.endsWith('.pdf') || n.endsWith('.pdf');
  }

  factory ArchivoAdjuntoEntrega.fromJson(Map<String, dynamic> j) =>
      ArchivoAdjuntoEntrega(
        url: j['url'] ?? '',
        nombre: j['nombre'],
        tamano: j['tamano'] == null ? null : _int(j['tamano']),
        tipo: j['tipo'],
      );
}
