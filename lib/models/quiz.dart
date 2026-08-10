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

/// Pregunta del quiz tal como la ve el estudiante (sin la respuesta
/// correcta). GET /materiales/temas/:id/quiz
class QuizPregunta {
  final int id;
  final int temaId;
  final String pregunta;
  final List<String> opciones;
  final int orden;

  QuizPregunta({
    required this.id,
    required this.temaId,
    required this.pregunta,
    required this.opciones,
    required this.orden,
  });

  factory QuizPregunta.fromJson(Map<String, dynamic> json) => QuizPregunta(
    id: json['id'],
    temaId: json['tema_id'],
    pregunta: json['pregunta'] ?? '',
    opciones: (json['opciones'] as List? ?? []).map((e) => e.toString()).toList(),
    orden: _toInt(json['orden']),
  );
}

/// Resultado de una pregunta puntual dentro de un intento ya corregido.
class ResultadoPregunta {
  final int quizId;
  final int respuestaDada;
  final bool esCorrecta;
  final int? respuestaCorrecta;
  final String? explicacion;

  ResultadoPregunta({
    required this.quizId,
    required this.respuestaDada,
    required this.esCorrecta,
    this.respuestaCorrecta,
    this.explicacion,
  });

  factory ResultadoPregunta.fromJson(Map<String, dynamic> json) => ResultadoPregunta(
    quizId: json['quiz_id'],
    respuestaDada: _toInt(json['respuesta_dada']),
    esCorrecta: json['es_correcta'] ?? false,
    respuestaCorrecta: json['respuesta_correcta'] == null ? null : _toInt(json['respuesta_correcta']),
    explicacion: json['explicacion'],
  );
}

/// Un intento de quiz ya corregido (el último del estudiante, o el que
/// acaba de enviar).
class IntentoQuiz {
  final int id;
  final int temaId;
  final List<ResultadoPregunta> respuestas;
  final int totalPreguntas;
  final int correctas;
  final double puntaje;
  final String? createdAt;

  IntentoQuiz({
    required this.id,
    required this.temaId,
    required this.respuestas,
    required this.totalPreguntas,
    required this.correctas,
    required this.puntaje,
    this.createdAt,
  });

  factory IntentoQuiz.fromJson(Map<String, dynamic> json) => IntentoQuiz(
    id: json['id'],
    temaId: json['tema_id'],
    respuestas: (json['respuestas'] as List? ?? [])
        .map((e) => ResultadoPregunta.fromJson(e as Map<String, dynamic>))
        .toList(),
    totalPreguntas: _toInt(json['total_preguntas']),
    correctas: _toInt(json['correctas']),
    puntaje: _toDouble(json['puntaje']) ?? 0,
    createdAt: json['created_at'],
  );
}

/// Respuesta completa de POST /materiales/temas/:id/quiz/responder
class QuizResultado {
  final IntentoQuiz intento;
  final List<ResultadoPregunta> resultados;
  final int correctas;
  final int total;
  final double puntaje;

  QuizResultado({
    required this.intento,
    required this.resultados,
    required this.correctas,
    required this.total,
    required this.puntaje,
  });

  factory QuizResultado.fromJson(Map<String, dynamic> json) => QuizResultado(
    intento: IntentoQuiz.fromJson(json['intento'] as Map<String, dynamic>),
    resultados: (json['resultados'] as List? ?? [])
        .map((e) => ResultadoPregunta.fromJson(e as Map<String, dynamic>))
        .toList(),
    correctas: _toInt(json['correctas']),
    total: _toInt(json['total']),
    puntaje: _toDouble(json['puntaje']) ?? 0,
  );
}