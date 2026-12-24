// models/examen_virtual_docente.dart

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

/// Representa el resumen de un estudiante y su intento en la lista de monitoreo docente.
class IntentoDocenteItem {
  final int matriculaId;
  final int estudianteId;
  final String estudianteCodigo;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String? estudianteFoto;
  final int? intentoId;
  final String estadoIntento; // 'sin_iniciar', 'en_progreso', 'entregado', 'expirado'
  final String? iniciadoEn;
  final String? entregadoEn;
  final double? puntajeObtenido;
  final bool calificadoCompleto;
  final double? calificacionOficial;
  final int respuestasPendientesCalificar;

  IntentoDocenteItem({
    required this.matriculaId,
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    this.estudianteFoto,
    this.intentoId,
    this.estadoIntento = 'sin_iniciar',
    this.iniciadoEn,
    this.entregadoEn,
    this.puntajeObtenido,
    this.calificadoCompleto = false,
    this.calificacionOficial,
    this.respuestasPendientesCalificar = 0,
  });

  String get nombreCompleto => '$estudianteApellidos, $estudianteNombres'.trim();

  bool get haEntregado => estadoIntento == 'entregado';
  bool get tienePendientes => haEntregado && !calificadoCompleto;

  factory IntentoDocenteItem.fromJson(Map<String, dynamic> j) => IntentoDocenteItem(
    matriculaId: _int(j['matricula_id']),
    estudianteId: _int(j['estudiante_id']),
    estudianteCodigo: j['estudiante_codigo']?.toString() ?? '',
    estudianteNombres: j['estudiante_nombres']?.toString() ?? '',
    estudianteApellidos: j['estudiante_apellidos']?.toString() ?? '',
    estudianteFoto: j['estudiante_foto']?.toString(),
    intentoId: j['intento_id'] == null ? null : _int(j['intento_id']),
    estadoIntento: j['estado_intento']?.toString() ?? 'sin_iniciar',
    iniciadoEn: j['iniciado_en']?.toString(),
    entregadoEn: j['entregado_en']?.toString(),
    puntajeObtenido: _doubleOrNull(j['puntaje_obtenido']),
    calificadoCompleto: j['calificado_completo'] == true,
    calificacionOficial: _doubleOrNull(j['calificacion_oficial']),
    respuestasPendientesCalificar: _int(j['respuestas_pendientes_calificar']),
  );
}

/// Cada pregunta con la respuesta registrada por el estudiante (y datos de calificación).
class PreguntaRespuestaDocente {
  final int preguntaId;
  final String tipo; // 'opcion_multiple', 'verdadero_falso', 'respuesta_corta', 'desarrollo'
  final String pregunta;
  final List<String> opciones;
  final int? respuestaCorrecta;
  final String? respuestaEsperada;
  final double puntosMaximos;
  final bool requiereArchivo;
  final int orden;
  final int? respuestaId;
  final int? respuestaOpcion;
  final String? respuestaTexto;
  final String? archivoUrl;
  final String? archivoPublicId;
  final bool? esCorrecta;
  final double? puntajeObtenido;
  final String? retroalimentacion;

  PreguntaRespuestaDocente({
    required this.preguntaId,
    required this.tipo,
    required this.pregunta,
    this.opciones = const [],
    this.respuestaCorrecta,
    this.respuestaEsperada,
    required this.puntosMaximos,
    this.requiereArchivo = false,
    this.orden = 1,
    this.respuestaId,
    this.respuestaOpcion,
    this.respuestaTexto,
    this.archivoUrl,
    this.archivoPublicId,
    this.esCorrecta,
    this.puntajeObtenido,
    this.retroalimentacion,
  });

  bool get esSubjetiva => tipo == 'desarrollo' || tipo == 'respuesta_corta';
  bool get esObjetiva => !esSubjetiva;
  bool get respondio => respuestaOpcion != null || (respuestaTexto != null && respuestaTexto!.trim().isNotEmpty);

  factory PreguntaRespuestaDocente.fromJson(Map<String, dynamic> j) {
    final rawOps = j['opciones'];
    List<String> ops = [];
    if (rawOps is List) {
      ops = rawOps.map((e) => e.toString()).toList();
    } else if (rawOps is String) {
      try {
        // En caso de que postgres retorne JSON string
        final parsed = rawOps.replaceAll('[', '').replaceAll(']', '').split(',');
        ops = parsed.map((e) => e.replaceAll('"', '').trim()).where((e) => e.isNotEmpty).toList();
      } catch (_) {}
    }

    return PreguntaRespuestaDocente(
      preguntaId: _int(j['pregunta_id']),
      tipo: j['tipo']?.toString() ?? 'opcion_multiple',
      pregunta: j['pregunta']?.toString() ?? '',
      opciones: ops,
      respuestaCorrecta: j['respuesta_correcta'] == null ? null : _int(j['respuesta_correcta']),
      respuestaEsperada: j['respuesta_esperada']?.toString(),
      puntosMaximos: _double(j['puntos_maximos'], 10),
      requiereArchivo: j['requiere_archivo'] == true,
      orden: _int(j['orden'], 1),
      respuestaId: j['respuesta_id'] == null ? null : _int(j['respuesta_id']),
      respuestaOpcion: j['respuesta_opcion'] == null ? null : _int(j['respuesta_opcion']),
      respuestaTexto: j['respuesta_texto']?.toString(),
      archivoUrl: j['archivo_url']?.toString(),
      archivoPublicId: j['archivo_public_id']?.toString(),
      esCorrecta: j['es_correcta'] == null ? null : (j['es_correcta'] == true),
      puntajeObtenido: _doubleOrNull(j['puntaje_obtenido']),
      retroalimentacion: j['retroalimentacion']?.toString(),
    );
  }

  PreguntaRespuestaDocente copyWith({
    double? puntajeObtenido,
    String? retroalimentacion,
  }) {
    return PreguntaRespuestaDocente(
      preguntaId: preguntaId,
      tipo: tipo,
      pregunta: pregunta,
      opciones: opciones,
      respuestaCorrecta: respuestaCorrecta,
      respuestaEsperada: respuestaEsperada,
      puntosMaximos: puntosMaximos,
      requiereArchivo: requiereArchivo,
      orden: orden,
      respuestaId: respuestaId,
      respuestaOpcion: respuestaOpcion,
      respuestaTexto: respuestaTexto,
      archivoUrl: archivoUrl,
      archivoPublicId: archivoPublicId,
      esCorrecta: esCorrecta,
      puntajeObtenido: puntajeObtenido ?? this.puntajeObtenido,
      retroalimentacion: retroalimentacion ?? this.retroalimentacion,
    );
  }
}

/// Detalle completo de un intento para que el docente pueda calificar.
class DetalleIntentoDocente {
  final int id;
  final int evaluacionId;
  final String evaluacionNombre;
  final double evaluacionPuntajeMaximo;
  final int matriculaId;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String estudianteCodigo;
  final String estado;
  final String? iniciadoEn;
  final String? entregadoEn;
  final double puntajeObtenido;
  final bool calificadoCompleto;
  final List<PreguntaRespuestaDocente> preguntas;

  DetalleIntentoDocente({
    required this.id,
    required this.evaluacionId,
    required this.evaluacionNombre,
    required this.evaluacionPuntajeMaximo,
    required this.matriculaId,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    required this.estudianteCodigo,
    required this.estado,
    this.iniciadoEn,
    this.entregadoEn,
    required this.puntajeObtenido,
    this.calificadoCompleto = false,
    required this.preguntas,
  });

  String get nombreEstudianteCompleto => '$estudianteApellidos, $estudianteNombres'.trim();

  factory DetalleIntentoDocente.fromJson(Map<String, dynamic> j) {
    final rawPreguntas = (j['preguntas'] as List?) ?? [];
    return DetalleIntentoDocente(
      id: _int(j['id']),
      evaluacionId: _int(j['evaluacion_id']),
      evaluacionNombre: j['evaluacion_nombre']?.toString() ?? '',
      evaluacionPuntajeMaximo: _double(j['evaluacion_puntaje_maximo'], 100),
      matriculaId: _int(j['matricula_id']),
      estudianteNombres: j['estudiante_nombres']?.toString() ?? '',
      estudianteApellidos: j['estudiante_apellidos']?.toString() ?? '',
      estudianteCodigo: j['estudiante_codigo']?.toString() ?? '',
      estado: j['estado']?.toString() ?? 'en_progreso',
      iniciadoEn: j['iniciado_en']?.toString(),
      entregadoEn: j['entregado_en']?.toString(),
      puntajeObtenido: _double(j['puntaje_obtenido'], 0),
      calificadoCompleto: j['calificado_completo'] == true,
      preguntas: rawPreguntas.map((p) => PreguntaRespuestaDocente.fromJson(p as Map<String, dynamic>)).toList(),
    );
  }
}
