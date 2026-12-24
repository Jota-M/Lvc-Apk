// services/temario_docente_service.dart
import 'api_client.dart';
import '../models/temario_docente.dart';

class TemarioDocenteService {
  /// GET /materiales/unidades/temario/:grado_materia_id
  static Future<List<TemarioFila>> getTemario({
    required int gradoMateriaId,
    int? periodoEvaluacionId,
  }) async {
    final response = await ApiClient.instance.get(
      '/materiales/unidades/temario/$gradoMateriaId',
      queryParameters: {if (periodoEvaluacionId != null) 'periodo_evaluacion_id': periodoEvaluacionId},
    );
    final lista = response.data['data']['temario'] as List;
    return lista.map((e) => TemarioFila.fromJson(e as Map<String, dynamic>)).toList();
  }

  // ── Unidades ─────────────────────────────────────────────────────────

  static Future<UnidadTematica> crearUnidad({
    required int gradoMateriaId,
    int? periodoEvaluacionId,
    required int numeroUnidad,
    required String titulo,
    String? descripcion,
    String? objetivos,
    String? fechaInicioPrevista,
    String? fechaFinPrevista,
  }) async {
    final response = await ApiClient.instance.post(
      '/materiales/unidades',
      data: {
        'grado_materia_id': gradoMateriaId,
        if (periodoEvaluacionId != null) 'periodo_evaluacion_id': periodoEvaluacionId,
        'numero_unidad': numeroUnidad,
        'titulo': titulo,
        if (descripcion != null && descripcion.isNotEmpty) 'descripcion': descripcion,
        if (objetivos != null && objetivos.isNotEmpty) 'objetivos': objetivos,
        if (fechaInicioPrevista != null) 'fecha_inicio_prevista': fechaInicioPrevista,
        if (fechaFinPrevista != null) 'fecha_fin_prevista': fechaFinPrevista,
      },
    );
    return UnidadTematica.fromJson(response.data['data']['unidad'] as Map<String, dynamic>);
  }

  static Future<UnidadTematica> actualizarUnidad({
    required int id,
    int? numeroUnidad,
    String? titulo,
    String? descripcion,
    String? objetivos,
    String? fechaInicioPrevista,
    String? fechaFinPrevista,
  }) async {
    final response = await ApiClient.instance.put(
      '/materiales/unidades/$id',
      data: {
        if (numeroUnidad != null) 'numero_unidad': numeroUnidad,
        if (titulo != null) 'titulo': titulo,
        if (descripcion != null) 'descripcion': descripcion,
        if (objetivos != null) 'objetivos': objetivos,
        if (fechaInicioPrevista != null) 'fecha_inicio_prevista': fechaInicioPrevista,
        if (fechaFinPrevista != null) 'fecha_fin_prevista': fechaFinPrevista,
      },
    );
    return UnidadTematica.fromJson(response.data['data']['unidad'] as Map<String, dynamic>);
  }

  static Future<void> eliminarUnidad(int id) async {
    await ApiClient.instance.delete('/materiales/unidades/$id');
  }

  // ── Temas ────────────────────────────────────────────────────────────

  static Future<TemaCompleto> crearTema({
    required int unidadTematicaId,
    required int numeroTema,
    required String titulo,
    String? descripcion,
    String? contenido,
    List<String>? palabrasClave,
    int? duracionEstimada,
    bool esObligatorio = true,
    NivelDificultad? nivelDificultad,
  }) async {
    final response = await ApiClient.instance.post(
      '/materiales/temas',
      data: {
        'unidad_tematica_id': unidadTematicaId,
        'numero_tema': numeroTema,
        'titulo': titulo,
        if (descripcion != null && descripcion.isNotEmpty) 'descripcion': descripcion,
        if (contenido != null && contenido.isNotEmpty) 'contenido': contenido,
        if (palabrasClave != null && palabrasClave.isNotEmpty) 'palabras_clave': palabrasClave,
        if (duracionEstimada != null) 'duracion_estimada': duracionEstimada,
        'es_obligatorio': esObligatorio,
        if (nivelDificultad != null) 'nivel_dificultad': nivelDificultad.valor,
      },
    );
    return TemaCompleto.fromJson(response.data['data']['tema'] as Map<String, dynamic>);
  }

  static Future<TemaCompleto> actualizarTema({
    required int id,
    int? numeroTema,
    String? titulo,
    String? descripcion,
    String? contenido,
    List<String>? palabrasClave,
    int? duracionEstimada,
    bool? esObligatorio,
    NivelDificultad? nivelDificultad,
  }) async {
    final response = await ApiClient.instance.put(
      '/materiales/temas/$id',
      data: {
        if (numeroTema != null) 'numero_tema': numeroTema,
        if (titulo != null) 'titulo': titulo,
        if (descripcion != null) 'descripcion': descripcion,
        if (contenido != null) 'contenido': contenido,
        if (palabrasClave != null) 'palabras_clave': palabrasClave,
        if (duracionEstimada != null) 'duracion_estimada': duracionEstimada,
        if (esObligatorio != null) 'es_obligatorio': esObligatorio,
        if (nivelDificultad != null) 'nivel_dificultad': nivelDificultad.valor,
      },
    );
    return TemaCompleto.fromJson(response.data['data']['tema'] as Map<String, dynamic>);
  }

  static Future<void> eliminarTema(int id) async {
    await ApiClient.instance.delete('/materiales/temas/$id');
  }

  /// GET /materiales/temas/:id
  static Future<TemaCompleto> obtenerTema(int id) async {
    final response = await ApiClient.instance.get('/materiales/temas/$id');
    return TemaCompleto.fromJson(response.data['data']['tema'] as Map<String, dynamic>);
  }

  /// POST /materiales/temas/:id/generar-contenido?forzar=true
  /// Genera contenido para un tema usando Gemini IA
  static Future<TemaCompleto> generarContenidoTema(int id, {bool forzar = false}) async {
    final response = await ApiClient.instance.post(
      '/materiales/temas/$id/generar-contenido',
      queryParameters: {if (forzar) 'forzar': 'true'},
    );
    final data = response.data['data'] as Map<String, dynamic>;
    final temaData = data['tema'] ?? data;
    return TemaCompleto.fromJson(temaData as Map<String, dynamic>);
  }

  /// PUT /materiales/temas/:id
  /// Guarda el contenido en Markdown editado manualmente por el docente
  static Future<TemaCompleto> actualizarContenidoTema(int id, String contenido) async {
    final response = await ApiClient.instance.put(
      '/materiales/temas/$id',
      data: {'contenido': contenido},
    );
    return TemaCompleto.fromJson(response.data['data']['tema'] as Map<String, dynamic>);
  }

  /// POST /materiales/temas/:id/generar-quiz
  /// Genera un quiz de preguntas con Gemini IA basado en el contenido del tema
  static Future<List<QuizPreguntaDocente>> generarQuizTema(int id, {int cantidadPreguntas = 5}) async {
    final response = await ApiClient.instance.post(
      '/materiales/temas/$id/generar-quiz',
      data: {'cantidad_preguntas': cantidadPreguntas},
    );
    final lista = response.data['data']['preguntas'] as List? ?? [];
    return lista.map((e) => QuizPreguntaDocente.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /materiales/temas/:id/quiz/completo
  /// Lista las preguntas con respuesta correcta para el docente
  static Future<List<QuizPreguntaDocente>> getQuizTema(int id) async {
    final response = await ApiClient.instance.get('/materiales/temas/$id/quiz/completo');
    final lista = response.data['data']['preguntas'] as List? ?? [];
    return lista.map((e) => QuizPreguntaDocente.fromJson(e as Map<String, dynamic>)).toList();
  }
}