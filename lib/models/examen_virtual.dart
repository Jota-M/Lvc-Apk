// models/examen_virtual.dart

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

double _double(dynamic v, [double def = 0]) {
  if (v == null) return def;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? def;
  return def;
}

enum TipoPreguntaExamen {
  opcionMultiple,
  verdaderoFalso,
  respuestaCorta,
  desarrollo,
}

extension TipoPreguntaExamenX on TipoPreguntaExamen {
  String get valor {
    switch (this) {
      case TipoPreguntaExamen.opcionMultiple:
        return 'opcion_multiple';
      case TipoPreguntaExamen.verdaderoFalso:
        return 'verdadero_falso';
      case TipoPreguntaExamen.respuestaCorta:
        return 'respuesta_corta';
      case TipoPreguntaExamen.desarrollo:
        return 'desarrollo';
    }
  }

  String get label {
    switch (this) {
      case TipoPreguntaExamen.opcionMultiple:
        return 'Opción Múltiple';
      case TipoPreguntaExamen.verdaderoFalso:
        return 'Verdadero / Falso';
      case TipoPreguntaExamen.respuestaCorta:
        return 'Respuesta Corta';
      case TipoPreguntaExamen.desarrollo:
        return 'Desarrollo';
    }
  }

  int get colorHex {
    switch (this) {
      case TipoPreguntaExamen.opcionMultiple:
        return 0xFF3B82F6; // Azul
      case TipoPreguntaExamen.verdaderoFalso:
        return 0xFF10B981; // Verde
      case TipoPreguntaExamen.respuestaCorta:
        return 0xFFEC4899; // Rosa
      case TipoPreguntaExamen.desarrollo:
        return 0xFFF59E0B; // Naranja
    }
  }

  static TipoPreguntaExamen fromString(String? v) {
    switch (v) {
      case 'verdadero_falso':
        return TipoPreguntaExamen.verdaderoFalso;
      case 'respuesta_corta':
        return TipoPreguntaExamen.respuestaCorta;
      case 'desarrollo':
        return TipoPreguntaExamen.desarrollo;
      case 'opcion_multiple':
      default:
        return TipoPreguntaExamen.opcionMultiple;
    }
  }
}

class PreguntaExamen {
  int id;
  int? evaluacionId;
  TipoPreguntaExamen tipo;
  String pregunta;
  List<String> opciones;
  int? respuestaCorrecta;
  String? respuestaEsperada;
  double puntos;
  bool requiereArchivo;
  int orden;
  bool activo;
  bool generadoPorIa;

  PreguntaExamen({
    required this.id,
    this.evaluacionId,
    required this.tipo,
    required this.pregunta,
    this.opciones = const [],
    this.respuestaCorrecta,
    this.respuestaEsperada,
    this.puntos = 10,
    this.requiereArchivo = false,
    this.orden = 1,
    this.activo = true,
    this.generadoPorIa = false,
  });

  factory PreguntaExamen.fromJson(Map<String, dynamic> j) {
    final rawOpciones = j['opciones'];
    List<String> ops = [];
    if (rawOpciones is List) {
      ops = rawOpciones.map((e) => e.toString()).toList();
    }

    return PreguntaExamen(
      id: _int(j['id']),
      evaluacionId: j['evaluacion_id'] == null ? null : _int(j['evaluacion_id']),
      tipo: TipoPreguntaExamenX.fromString(j['tipo']?.toString()),
      pregunta: j['pregunta']?.toString() ?? '',
      opciones: ops,
      respuestaCorrecta: j['respuesta_correcta'] == null ? null : _int(j['respuesta_correcta']),
      respuestaEsperada: j['respuesta_esperada']?.toString(),
      puntos: _double(j['puntos'], 10),
      requiereArchivo: j['requiere_archivo'] == true,
      orden: _int(j['orden'], 1),
      activo: j['activo'] != false,
      generadoPorIa: j['generado_por_ia'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    if (evaluacionId != null) 'evaluacion_id': evaluacionId,
    'tipo': tipo.valor,
    'pregunta': pregunta,
    'opciones': opciones,
    'respuesta_correcta': respuestaCorrecta,
    'respuesta_esperada': respuestaEsperada,
    'puntos': puntos,
    'requiere_archivo': requiereArchivo,
    'orden': orden,
    'activo': activo,
    'generado_por_ia': generadoPorIa,
  };

  PreguntaExamen copyWith({
    int? id,
    int? evaluacionId,
    TipoPreguntaExamen? tipo,
    String? pregunta,
    List<String>? opciones,
    int? respuestaCorrecta,
    String? respuestaEsperada,
    double? puntos,
    bool? requiereArchivo,
    int? orden,
    bool? activo,
    bool? generadoPorIa,
  }) {
    return PreguntaExamen(
      id: id ?? this.id,
      evaluacionId: evaluacionId ?? this.evaluacionId,
      tipo: tipo ?? this.tipo,
      pregunta: pregunta ?? this.pregunta,
      opciones: opciones ?? List.from(this.opciones),
      respuestaCorrecta: respuestaCorrecta ?? this.respuestaCorrecta,
      respuestaEsperada: respuestaEsperada ?? this.respuestaEsperada,
      puntos: puntos ?? this.puntos,
      requiereArchivo: requiereArchivo ?? this.requiereArchivo,
      orden: orden ?? this.orden,
      activo: activo ?? this.activo,
      generadoPorIa: generadoPorIa ?? this.generadoPorIa,
    );
  }
}

class ConfiguracionExamen {
  int duracionMinutos;
  String? fechaHoraInicio;
  String? fechaHoraFin;
  int intentosPermitidos;
  bool ordenAleatorio;

  ConfiguracionExamen({
    this.duracionMinutos = 60,
    this.fechaHoraInicio,
    this.fechaHoraFin,
    this.intentosPermitidos = 1,
    this.ordenAleatorio = false,
  });

  factory ConfiguracionExamen.fromJson(Map<String, dynamic> j) {
    return ConfiguracionExamen(
      duracionMinutos: _int(j['duracion_minutos'], 60),
      fechaHoraInicio: j['fecha_hora_inicio']?.toString(),
      fechaHoraFin: j['fecha_hora_fin']?.toString(),
      intentosPermitidos: _int(j['intentos_permitidos'], 1),
      ordenAleatorio: j['orden_aleatorio'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'duracion_minutos': duracionMinutos,
    if (fechaHoraInicio != null) 'fecha_hora_inicio': fechaHoraInicio,
    if (fechaHoraFin != null) 'fecha_hora_fin': fechaHoraFin,
    'intentos_permitidos': intentosPermitidos,
    'orden_aleatorio': ordenAleatorio,
  };
}

class GenerarExamenIAParams {
  final int? temaId;
  final String temaTitulo;
  final String? contenidoPersonalizado;
  final String nivelDificultad; // 'facil', 'medio', 'dificil'
  final int cantidadOpcionMultiple;
  final int cantidadVerdaderoFalso;
  final int cantidadDesarrollo;

  GenerarExamenIAParams({
    this.temaId,
    required this.temaTitulo,
    this.contenidoPersonalizado,
    this.nivelDificultad = 'medio',
    this.cantidadOpcionMultiple = 5,
    this.cantidadVerdaderoFalso = 2,
    this.cantidadDesarrollo = 1,
  });

  Map<String, dynamic> toJson() => {
    if (temaId != null) 'tema_id': temaId,
    'temaTitulo': temaTitulo,
    if (contenidoPersonalizado != null && contenidoPersonalizado!.isNotEmpty)
      'contenidoPersonalizado': contenidoPersonalizado,
    'nivelDificultad': nivelDificultad,
    'cantidadOpcionMultiple': cantidadOpcionMultiple,
    'cantidadVerdaderoFalso': cantidadVerdaderoFalso,
    'cantidadDesarrollo': cantidadDesarrollo,
  };
}

class RespuestaExamenEstudiante {
  final int id;
  final int preguntaId;
  int? respuestaOpcion;
  String? respuestaTexto;
  String? archivoUrl;
  String? archivoPublicId;
  double? puntajeObtenido;

  RespuestaExamenEstudiante({
    required this.id,
    required this.preguntaId,
    this.respuestaOpcion,
    this.respuestaTexto,
    this.archivoUrl,
    this.archivoPublicId,
    this.puntajeObtenido,
  });

  factory RespuestaExamenEstudiante.fromJson(Map<String, dynamic> j) => RespuestaExamenEstudiante(
    id: _int(j['id']),
    preguntaId: _int(j['pregunta_id']),
    respuestaOpcion: j['respuesta_opcion'] == null ? null : _int(j['respuesta_opcion']),
    respuestaTexto: j['respuesta_texto']?.toString(),
    archivoUrl: j['archivo_url']?.toString(),
    archivoPublicId: j['archivo_public_id']?.toString(),
    puntajeObtenido: j['puntaje_obtenido'] == null ? null : _double(j['puntaje_obtenido']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'pregunta_id': preguntaId,
    'respuesta_opcion': respuestaOpcion,
    'respuesta_texto': respuestaTexto,
    'archivo_url': archivoUrl,
    'archivo_public_id': archivoPublicId,
    'puntaje_obtenido': puntajeObtenido,
  };
}

class IntentoExamenEstudiante {
  final int id;
  final int evaluacionId;
  final int matriculaId;
  final String estado; // 'en_progreso', 'entregado', 'expirado'
  final String? iniciadoEn;
  final String? entregadoEn;
  final double? puntajeObtenido;
  final bool calificadoCompleto;

  IntentoExamenEstudiante({
    required this.id,
    required this.evaluacionId,
    required this.matriculaId,
    required this.estado,
    this.iniciadoEn,
    this.entregadoEn,
    this.puntajeObtenido,
    this.calificadoCompleto = false,
  });

  factory IntentoExamenEstudiante.fromJson(Map<String, dynamic> j) => IntentoExamenEstudiante(
    id: _int(j['id']),
    evaluacionId: _int(j['evaluacion_id']),
    matriculaId: _int(j['matricula_id']),
    estado: j['estado']?.toString() ?? 'en_progreso',
    iniciadoEn: j['iniciado_en']?.toString(),
    entregadoEn: j['entregado_en']?.toString(),
    puntajeObtenido: j['puntaje_obtenido'] == null ? null : _double(j['puntaje_obtenido']),
    calificadoCompleto: j['calificado_completo'] == true,
  );
}

class IniciarExamenResponse {
  final IntentoExamenEstudiante? intento;
  final int evaluacionId;
  final String evaluacionNombre;
  final String? evaluacionDescripcion;
  final int? duracionMinutos;
  final double puntajeMaximo;
  final int? segundosRestantes;
  final List<PreguntaExamen> preguntas;
  final List<RespuestaExamenEstudiante> respuestas;
  final bool yaFinalizado;
  final String? mensaje;

  IniciarExamenResponse({
    this.intento,
    required this.evaluacionId,
    required this.evaluacionNombre,
    this.evaluacionDescripcion,
    this.duracionMinutos,
    required this.puntajeMaximo,
    this.segundosRestantes,
    required this.preguntas,
    required this.respuestas,
    this.yaFinalizado = false,
    this.mensaje,
  });

  factory IniciarExamenResponse.fromJson(Map<String, dynamic> j) {
    final rawIntento = j['intento'];
    final rawEval = j['evaluacion'] as Map<String, dynamic>?;
    final rawPreguntas = (j['preguntas'] as List?) ?? [];
    final rawRespuestas = (j['respuestas'] as List?) ?? [];

    return IniciarExamenResponse(
      intento: rawIntento != null ? IntentoExamenEstudiante.fromJson(rawIntento as Map<String, dynamic>) : null,
      evaluacionId: rawEval != null ? _int(rawEval['id']) : 0,
      evaluacionNombre: rawEval != null ? (rawEval['nombre']?.toString() ?? '') : '',
      evaluacionDescripcion: rawEval?['descripcion']?.toString(),
      duracionMinutos: rawEval?['duracion_minutos'] == null ? null : _int(rawEval!['duracion_minutos']),
      puntajeMaximo: rawEval != null ? _double(rawEval['puntaje_maximo']) : 100,
      segundosRestantes: j['segundos_restantes'] == null ? null : _int(j['segundos_restantes']),
      preguntas: rawPreguntas.map((p) => PreguntaExamen.fromJson(p as Map<String, dynamic>)).toList(),
      respuestas: rawRespuestas.map((r) => RespuestaExamenEstudiante.fromJson(r as Map<String, dynamic>)).toList(),
      yaFinalizado: j['ya_finalizado'] == true,
      mensaje: j['mensaje']?.toString(),
    );
  }
}
