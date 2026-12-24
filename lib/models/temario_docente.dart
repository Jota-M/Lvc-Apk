// models/temario_docente.dart

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

/// Nivel de dificultad de un tema — mismo enum que NivelDificultad en materialTypes.ts
enum NivelDificultad { basico, intermedio, avanzado }

extension NivelDificultadX on NivelDificultad {
  String get valor {
    switch (this) {
      case NivelDificultad.basico:
        return 'basico';
      case NivelDificultad.intermedio:
        return 'intermedio';
      case NivelDificultad.avanzado:
        return 'avanzado';
    }
  }

  String get label {
    switch (this) {
      case NivelDificultad.basico:
        return 'Básico';
      case NivelDificultad.intermedio:
        return 'Intermedio';
      case NivelDificultad.avanzado:
        return 'Avanzado';
    }
  }

  static NivelDificultad? fromString(String? v) {
    switch (v) {
      case 'basico':
        return NivelDificultad.basico;
      case 'intermedio':
        return NivelDificultad.intermedio;
      case 'avanzado':
        return NivelDificultad.avanzado;
      default:
        return null;
    }
  }
}

/// Fila de GET /materiales/unidades/temario/:grado_materia_id — un tema por
/// fila, con los datos de su unidad repetidos (igual que TemarioItem en
/// materialTypes.ts). Se agrupa en el cliente con [UnidadTemario.agrupar].
class TemarioFila {
  final int unidadId;
  final int unidadNumero;
  final String unidadTitulo;
  final String? unidadDescripcion;
  final int temaId;
  final int temaNumero;
  final String temaTitulo;
  final String? temaDescripcion;
  final NivelDificultad? nivelDificultad;
  final int totalMateriales;

  TemarioFila({
    required this.unidadId,
    required this.unidadNumero,
    required this.unidadTitulo,
    this.unidadDescripcion,
    required this.temaId,
    required this.temaNumero,
    required this.temaTitulo,
    this.temaDescripcion,
    this.nivelDificultad,
    required this.totalMateriales,
  });

  factory TemarioFila.fromJson(Map<String, dynamic> j) => TemarioFila(
    unidadId: _int(j['unidad_id']),
    unidadNumero: _int(j['unidad_numero']),
    unidadTitulo: j['unidad_titulo'] ?? '',
    unidadDescripcion: j['unidad_descripcion'],
    temaId: _int(j['tema_id']),
    temaNumero: _int(j['tema_numero']),
    temaTitulo: j['tema_titulo'] ?? '',
    temaDescripcion: j['tema_descripcion'],
    nivelDificultad: NivelDificultadX.fromString(j['nivel_dificultad']),
    totalMateriales: _int(j['total_materiales']),
  );
}

/// Unidad agrupada con sus temas — vista de árbol que se muestra en pantalla.
class UnidadTemario {
  final int unidadId;
  final int numero;
  final String titulo;
  final String? descripcion;
  final List<TemarioFila> temas;

  UnidadTemario({required this.unidadId, required this.numero, required this.titulo, this.descripcion, required this.temas});

  static List<UnidadTemario> agrupar(List<TemarioFila> filas) {
    final mapa = <int, UnidadTemario>{};
    for (final f in filas) {
      mapa.putIfAbsent(
        f.unidadId,
            () => UnidadTemario(unidadId: f.unidadId, numero: f.unidadNumero, titulo: f.unidadTitulo, descripcion: f.unidadDescripcion, temas: []),
      );
      // Una unidad sin temas no aparece en absoluto en la respuesta plana del
      // backend (INNER JOIN), así que solo agregamos temas reales, nunca un
      // "tema vacío" placeholder.
      if (f.temaId != 0) mapa[f.unidadId]!.temas.add(f);
    }
    final lista = mapa.values.toList()..sort((a, b) => a.numero.compareTo(b.numero));
    for (final u in lista) {
      u.temas.sort((a, b) => a.temaNumero.compareTo(b.temaNumero));
    }
    return lista;
  }
}

/// Unidad temática completa — GET/POST/PUT /materiales/unidades
class UnidadTematica {
  final int id;
  final int gradoMateriaId;
  final int? periodoEvaluacionId;
  final int numeroUnidad;
  final String titulo;
  final String? descripcion;
  final String? objetivos;
  final String? fechaInicioPrevista;
  final String? fechaFinPrevista;
  final bool activo;

  UnidadTematica({
    required this.id,
    required this.gradoMateriaId,
    this.periodoEvaluacionId,
    required this.numeroUnidad,
    required this.titulo,
    this.descripcion,
    this.objetivos,
    this.fechaInicioPrevista,
    this.fechaFinPrevista,
    this.activo = true,
  });

  factory UnidadTematica.fromJson(Map<String, dynamic> j) => UnidadTematica(
    id: _int(j['id']),
    gradoMateriaId: _int(j['grado_materia_id']),
    periodoEvaluacionId: j['periodo_evaluacion_id'] == null ? null : _int(j['periodo_evaluacion_id']),
    numeroUnidad: _int(j['numero_unidad']),
    titulo: j['titulo'] ?? '',
    descripcion: j['descripcion'],
    objetivos: j['objetivos'],
    fechaInicioPrevista: j['fecha_inicio_prevista'],
    fechaFinPrevista: j['fecha_fin_prevista'],
    activo: j['activo'] ?? true,
  );
}

/// Tema completo — GET/POST/PUT /materiales/temas
class TemaCompleto {
  final int id;
  final int unidadTematicaId;
  final int numeroTema;
  final String titulo;
  final String? descripcion;
  final String? contenido;
  final List<String> palabrasClave;
  final int? duracionEstimada; // minutos
  final bool esObligatorio;
  final NivelDificultad? nivelDificultad;
  final bool activo;

  TemaCompleto({
    required this.id,
    required this.unidadTematicaId,
    required this.numeroTema,
    required this.titulo,
    this.descripcion,
    this.contenido,
    this.palabrasClave = const [],
    this.duracionEstimada,
    this.esObligatorio = true,
    this.nivelDificultad,
    this.activo = true,
  });

  factory TemaCompleto.fromJson(Map<String, dynamic> j) => TemaCompleto(
    id: _int(j['id']),
    unidadTematicaId: _int(j['unidad_tematica_id']),
    numeroTema: _int(j['numero_tema']),
    titulo: j['titulo'] ?? '',
    descripcion: j['descripcion'],
    contenido: j['contenido'],
    palabrasClave: (j['palabras_clave'] as List?)?.map((e) => e.toString()).toList() ?? const [],
    duracionEstimada: j['duracion_estimada'] == null ? null : _int(j['duracion_estimada']),
    esObligatorio: j['es_obligatorio'] ?? true,
    nivelDificultad: NivelDificultadX.fromString(j['nivel_dificultad']),
    activo: j['activo'] ?? true,
  );
}

/// Pregunta del quiz con respuesta correcta y explicación (para vista docente)
class QuizPreguntaDocente {
  final int id;
  final int temaId;
  final String pregunta;
  final List<String> opciones;
  final int respuestaCorrecta;
  final String? explicacion;
  final int orden;

  QuizPreguntaDocente({
    required this.id,
    required this.temaId,
    required this.pregunta,
    required this.opciones,
    required this.respuestaCorrecta,
    this.explicacion,
    this.orden = 0,
  });

  factory QuizPreguntaDocente.fromJson(Map<String, dynamic> json) => QuizPreguntaDocente(
    id: _int(json['id']),
    temaId: _int(json['tema_id']),
    pregunta: json['pregunta']?.toString() ?? '',
    opciones: (json['opciones'] as List? ?? []).map((e) => e.toString()).toList(),
    respuestaCorrecta: _int(json['respuesta_correcta']),
    explicacion: json['explicacion']?.toString(),
    orden: _int(json['orden']),
  );
}