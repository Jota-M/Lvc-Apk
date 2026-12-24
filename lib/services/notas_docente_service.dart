// services/notas_docente_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/notas_docente.dart';

class NotasDocenteService {
  /// GET /notas/mis-materias?periodo_evaluacion_id=X
  static Future<List<MateriaDocenteNotas>> misMaterias({
    int? periodoEvaluacionId,
  }) async {
    final response = await ApiClient.instance.get(
      '/notas/mis-materias',
      queryParameters: {'periodo_evaluacion_id': ?periodoEvaluacionId},
    );
    final materias = response.data['data']['materias'] as List;
    return materias
        .map((e) => MateriaDocenteNotas.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /notas/dimensiones
  static Future<List<DimensionEvaluacion>> dimensiones() async {
    final response = await ApiClient.instance.get('/notas/dimensiones');
    final dims = response.data['data']['dimensiones'] as List;
    return dims
        .map((e) => DimensionEvaluacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /notas/evaluaciones?asignacion_docente_id=X&periodo_evaluacion_id=Y
  static Future<List<Evaluacion>> evaluaciones({
    required int asignacionDocenteId,
    int? periodoEvaluacionId,
    int? dimensionEvaluacionId,
  }) async {
    final response = await ApiClient.instance.get(
      '/notas/evaluaciones',
      queryParameters: {
        'asignacion_docente_id': asignacionDocenteId,
        'periodo_evaluacion_id': ?periodoEvaluacionId,
        'dimension_evaluacion_id': ?dimensionEvaluacionId,
      },
    );
    final lista = response.data['data']['evaluaciones'] as List;
    return lista
        .map((e) => Evaluacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /notas/evaluaciones
  /// Crea una evaluación nueva. Devuelve la evaluación creada.
  static Future<Evaluacion> crearEvaluacion({
    required int asignacionDocenteId,
    required int dimensionEvaluacionId,
    required int periodoEvaluacionId,
    required String nombre,
    TipoEvaluacion? tipo,
    String? descripcion,
    String? instrucciones,
    String? fecha, // ISO yyyy-MM-dd
    String? fechaLimite,
    int? temaId,
    double puntajeMaximo = 100,
    double pesoEnDimension = 1,
    bool visibleParaPadres = false,
    bool permiteEntregaArchivo = false,
  }) async {
    final response = await ApiClient.instance.post(
      '/notas/evaluaciones',
      data: {
        'asignacion_docente_id': asignacionDocenteId,
        'dimension_evaluacion_id': dimensionEvaluacionId,
        'periodo_evaluacion_id': periodoEvaluacionId,
        'nombre': nombre,
        if (tipo != null) 'tipo': tipo.valor,
        if (descripcion != null && descripcion.isNotEmpty)
          'descripcion': descripcion,
        if (instrucciones != null && instrucciones.isNotEmpty)
          'instrucciones': instrucciones,
        'fecha': ?fecha,
        'fecha_limite': ?fechaLimite,
        'tema_id': ?temaId,
        'puntaje_maximo': puntajeMaximo,
        'peso_en_dimension': pesoEnDimension,
        'visible_para_padres': visibleParaPadres,
        'permite_entrega_archivo': permiteEntregaArchivo,
      },
    );
    return Evaluacion.fromJson(
      response.data['data']['evaluacion'] as Map<String, dynamic>,
    );
  }

  /// GET /notas/temario/:grado_materia_id
  /// Usado para poblar el selector de tema al crear una evaluación (SAB/HAC).
  static Future<List<TemaTemario>> temario({
    required int gradoMateriaId,
    int? periodoEvaluacionId,
  }) async {
    final response = await ApiClient.instance.get(
      '/notas/temario/$gradoMateriaId',
      queryParameters: {'periodo_evaluacion_id': ?periodoEvaluacionId},
    );
    final lista = response.data['data']['temario'] as List;
    return lista
        .map((e) => TemaTemario.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /notas/evaluaciones/:id/foto (multipart)
  static Future<void> subirFoto(int evaluacionId, File foto) async {
    final formData = FormData.fromMap({
      'foto': await MultipartFile.fromFile(
        foto.path,
        filename: foto.uri.pathSegments.last,
      ),
    });
    await ApiClient.instance.post(
      '/notas/evaluaciones/$evaluacionId/foto',
      data: formData,
    );
  }

  /// PUT /notas/evaluaciones/:id/rubrica
  /// Reemplaza toda la rúbrica en una sola operación. El backend valida
  /// que la suma de puntos no supere puntaje_maximo.
  static Future<void> reemplazarRubrica(
    int evaluacionId,
    List<CriterioRubrica> criterios,
  ) async {
    await ApiClient.instance.put(
      '/notas/evaluaciones/$evaluacionId/rubrica',
      data: {
        'criterios': [
          for (var i = 0; i < criterios.length; i++) criterios[i].toJson(i + 1),
        ],
      },
    );
  }

  /// GET /notas/calificaciones/evaluacion/:evaluacion_id
  /// Lista todos los estudiantes del paralelo con su nota (o sin ella aún).
  static Future<List<CalificacionEstudiante>> calificacionesPorEvaluacion(
    int evaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/notas/calificaciones/evaluacion/$evaluacionId',
    );
    final lista = response.data['data']['calificaciones'] as List;
    return lista
        .map((e) => CalificacionEstudiante.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /notas/calificaciones/masivo
  static Future<void> registrarMasivo({
    required int evaluacionId,
    required List<RegistroCalificacionItem> registros,
  }) async {
    await ApiClient.instance.post(
      '/notas/calificaciones/masivo',
      data: {
        'evaluacion_id': evaluacionId,
        'registros': registros.map((r) => r.toJson()).toList(),
      },
    );
  }

  /// Alias compatible para guardar calificaciones en bloque
  static Future<void> guardarCalificacionesBulk({
    required int evaluacionId,
    required List<RegistroCalificacionItem> registros,
  }) => registrarMasivo(evaluacionId: evaluacionId, registros: registros);

  /// PUT /notas/evaluaciones/:id
  static Future<Evaluacion> actualizarEvaluacion(
    int id,
    Map<String, dynamic> datos,
  ) async {
    final response = await ApiClient.instance.put(
      '/notas/evaluaciones/$id',
      data: datos,
    );
    return Evaluacion.fromJson(
      response.data['data']['evaluacion'] as Map<String, dynamic>,
    );
  }

  /// DELETE /notas/evaluaciones/:id
  static Future<void> eliminarEvaluacion(int id) async {
    await ApiClient.instance.delete('/notas/evaluaciones/$id');
  }

  /// GET /notas/curso/:paralelo_id
  /// Obtiene la sábana / centralizador consolidado del curso con notas de los 3 trimestres.
  static Future<Map<String, dynamic>> notasCurso(int paraleloId) async {
    final response = await ApiClient.instance.get('/notas/curso/$paraleloId');
    return response.data['data'] as Map<String, dynamic>;
  }

  /// GET /notas/evaluaciones/:evaluacion_id/entregas
  /// Lista las entregas de archivos realizadas por los estudiantes para una tarea/práctica
  static Future<List<EstudianteEntregaItem>> obtenerEntregasDocente(
    int evaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/notas/evaluaciones/$evaluacionId/entregas',
    );
    final lista = response.data['data']['entregas'] as List? ?? [];
    return lista
        .map((e) => EstudianteEntregaItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
