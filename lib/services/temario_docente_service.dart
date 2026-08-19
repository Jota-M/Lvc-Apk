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
}