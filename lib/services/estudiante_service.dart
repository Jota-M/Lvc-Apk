import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/estudiante_perfil.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';
import '../models/notas_materia.dart';
import '../models/asistencia.dart';
import '../models/horario.dart';
import '../models/materia_resumen.dart';
import '../models/tarea.dart';
import '../models/materiales.dart';
import '../models/favorito.dart';
import '../models/tema_contenido.dart';
import '../models/quiz.dart';

class EstudianteService {
  static Future<EstudiantePerfil> perfil() async {
    final response = await ApiClient.instance.get('/estudianted/perfil');
    return EstudiantePerfil.fromJson(response.data['data']['perfil']);
  }

  /// GET /estudianted/periodos-evaluacion
  /// Trimestres del período académico activo del estudiante.
  static Future<List<PeriodoEvaluacion>> periodosEvaluacion() async {
    final response = await ApiClient.instance.get(
      '/estudianted/periodos-evaluacion',
    );
    final periodos = response.data['data']['periodos'] as List;
    return periodos
        .map((e) => PeriodoEvaluacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /estudianted/notas/boletin/:periodo_evaluacion_id
  /// Boletín del trimestre: todas las materias con nota final y Ser/Saber/Hacer.
  static Future<List<BoletinItem>> boletin(int periodoEvaluacionId) async {
    final response = await ApiClient.instance.get(
      '/estudianted/notas/boletin/$periodoEvaluacionId',
    );
    final boletin = response.data['data']['boletin'] as List;
    return boletin
        .map((e) => BoletinItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /estudianted/notas/:grado_materia_id/:periodo_evaluacion_id
  /// Detalle de una materia: dimensiones + evaluaciones + nota final.
  static Future<NotasPorMateria> notasPorMateria(
    int gradoMateriaId,
    int periodoEvaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/estudianted/notas/$gradoMateriaId/$periodoEvaluacionId',
    );
    return NotasPorMateria.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ASISTENCIA
  // ─────────────────────────────────────────────────────────────
  /// Resumen porcentual de asistencia por materia.
  static Future<List<ReporteAsistenciaMateria>> asistenciaResumen({
    int? asignacionDocenteId,
    String? fechaInicio,
    String? fechaFin,
  }) async {
    final response = await ApiClient.instance.get(
      '/estudianted/asistencia',
      queryParameters: {
        'asignacion_docente_id': ?asignacionDocenteId,
        'fecha_inicio': ?fechaInicio,
        'fecha_fin': ?fechaFin,
      },
    );
    final reporte = response.data['data']['reporte'] as List;
    return reporte
        .map(
          (e) => ReporteAsistenciaMateria.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  /// GET /estudianted/asistencia/detalle
  /// Historial diario: fecha, materia, estado, si tenía permiso aprobado.
  static Future<List<AsistenciaDetalleItem>> asistenciaDetalle({
    int? asignacionDocenteId,
    String? fechaInicio,
    String? fechaFin,
  }) async {
    final response = await ApiClient.instance.get(
      '/estudianted/asistencia/detalle',
      queryParameters: {
        'asignacion_docente_id': ?asignacionDocenteId,
        'fecha_inicio': ?fechaInicio,
        'fecha_fin': ?fechaFin,
      },
    );
    final detalle = response.data['data']['detalle'] as List;
    return detalle
        .map((e) => AsistenciaDetalleItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /estudianted/horario
  /// Horario semanal del estudiante. Devuelve null si el horario del
  /// paralelo todavía no fue publicado (el backend responde 404 en ese caso).
  static Future<HorarioEstudiante?> horario() async {
    try {
      final response = await ApiClient.instance.get('/estudianted/horario');
      return HorarioEstudiante.fromJson(
        response.data['data']['horario'] as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// GET /estudianted/mis-materias
  /// Todas las materias del estudiante con resumen (materiales, progreso,
  /// nota final y asistencia). Query opcional: filtra por trimestre.
  static Future<List<MateriaResumen>> misMaterias({
    int? periodoEvaluacionId,
  }) async {
    try {
      final response = await ApiClient.instance.get(
        '/estudianted/mis-materias',
        queryParameters: {'periodo_evaluacion_id': ?periodoEvaluacionId},
      );
      final materias = response.data['data']['materias'] as List;
      return materias
          .map((e) => MateriaResumen.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      // El backend responde 404 cuando no hay materias activas para el
      // estudiante — lo tratamos como lista vacía, no como error.
      if (e.response?.statusCode == 404) return [];
      rethrow;
    }
  }

  /// GET /estudianted/tareas
  /// Evaluaciones publicadas con estado calculado (pendiente/entregado/
  /// atrasado/ausente). Query opcionales: periodo_evaluacion_id, estado.
  static Future<TareasResponse> tareas({
    int? periodoEvaluacionId,
    String? estado,
  }) async {
    final response = await ApiClient.instance.get(
      '/estudianted/tareas',
      queryParameters: {
        'periodo_evaluacion_id': ?periodoEvaluacionId,
        'estado': ?estado,
      },
    );
    return TareasResponse.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST /estudianted/tareas/:evaluacion_id/entrega (multipart/form-data)
  /// Sube el archivo de entrega del estudiante (imagen o PDF) con comentario opcional.
  static Future<Map<String, dynamic>> subirEntregaTarea({
    required int evaluacionId,
    required String filePath,
    required String fileName,
    String? comentario,
  }) async {
    final formMap = <String, dynamic>{
      'archivo': await MultipartFile.fromFile(filePath, filename: fileName),
      if (comentario != null && comentario.trim().isNotEmpty)
        'comentario': comentario.trim(),
    };
    final response = await ApiClient.instance.post(
      '/estudianted/tareas/$evaluacionId/entrega',
      data: FormData.fromMap(formMap),
    );
    return (response.data['data'] as Map<String, dynamic>?) ?? {};
  }

  /// POST /estudianted/autoevaluacion
  /// Registra la autoevaluación del estudiante (escala 1 a 5 pts y reflexiones)
  static Future<Map<String, dynamic>> enviarAutoevaluacion({
    required int evaluacionId,
    required double puntaje,
    Map<String, String>? respuestas,
    String? reflexion,
  }) async {
    final response = await ApiClient.instance.post(
      '/estudianted/autoevaluacion',
      data: {
        'evaluacion_id': evaluacionId,
        'puntaje': puntaje,
        'respuestas': ?respuestas,
        'reflexion': ?reflexion,
      },
    );
    return response.data as Map<String, dynamic>;
  }

  // ─────────────────────────────────────────────────────────────
  // TEMARIO Y MATERIALES
  // ─────────────────────────────────────────────────────────────

  /// GET /estudianted/mis-materias/:grado_materia_id/temario
  /// Filas planas (unidad × tema) — se agrupan en el cliente.
  static Future<List<TemarioUnidad>> temario(int gradoMateriaId) async {
    final response = await ApiClient.instance.get(
      '/estudianted/mis-materias/$gradoMateriaId/temario',
    );
    final filas = response.data['data']['temario'] as List;
    return TemarioUnidad.agruparDesdeFilas(filas);
  }

  /// GET /estudianted/materiales/:asignacion_docente_id
  /// Lista materiales publicados de una materia. Filtro opcional por tema.
  static Future<List<MaterialItem>> materiales(
    int asignacionDocenteId, {
    int? temaId,
  }) async {
    final response = await ApiClient.instance.get(
      '/estudianted/materiales/$asignacionDocenteId',
      queryParameters: {'tema_id': ?temaId, 'limit': 50},
    );
    final materiales = response.data['data']['materiales'] as List;
    return materiales
        .map((e) => MaterialItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /estudianted/material/:material_id/favorito
  /// Toggle: agrega si no existe, quita si ya existe. Devuelve el nuevo estado.
  static Future<bool> toggleFavorito(int materialId) async {
    final response = await ApiClient.instance.post(
      '/estudianted/material/$materialId/favorito',
    );
    return response.data['data']['accion'] == 'agregado';
  }

  /// POST /estudianted/material/:material_id/acceso
  /// Registra que el estudiante abrió/descargó el material (actualiza progreso).
  static Future<void> registrarAcceso(
    int materialId, {
    String tipoAccion = 'visualizacion',
  }) async {
    await ApiClient.instance.post(
      '/estudianted/material/$materialId/acceso',
      data: {'tipo_accion': tipoAccion, 'dispositivo': 'movil'},
    );
  }

  /// GET /estudianted/favoritos
  /// Materiales marcados como favoritos por el estudiante (global,
  /// sin importar la materia).
  static Future<List<FavoritoItem>> favoritos() async {
    final response = await ApiClient.instance.get('/estudianted/favoritos');
    final favoritos = response.data['data']['favoritos'] as List;
    return favoritos
        .map((e) => FavoritoItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /materiales/temas/:id
  /// Contenido completo del tema (markdown con IA). Nota: pega contra el
  /// router general /materiales (no /estudianted) — requiere permiso
  /// 'tema.leer' en el rol del usuario autenticado.
  static Future<TemaContenido> contenidoTema(int temaId) async {
    final response = await ApiClient.instance.get('/materiales/temas/$temaId');
    return TemaContenido.fromJson(
      response.data['data']['tema'] as Map<String, dynamic>,
    );
  }

  // ─────────────────────────────────────────────────────────────
  // PROGRESO
  // ─────────────────────────────────────────────────────────────

  /// PUT /estudianted/progreso/:tema_id
  /// Actualiza el progreso manual del estudiante en un tema.
  static Future<void> actualizarProgreso(
    int temaId, {
    String? estado,
    double? porcentajeAvance,
    int? tiempoDedicado,
  }) async {
    await ApiClient.instance.put(
      '/estudianted/progreso/$temaId',
      data: {
        'estado': ?estado,
        'porcentaje_avance': ?porcentajeAvance,
        'tiempo_dedicado': ?tiempoDedicado,
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // QUIZ
  // ─────────────────────────────────────────────────────────────

  static int? _matriculaIdCache;

  /// El endpoint de quiz necesita matricula_id explícito en el body/query
  /// (a diferencia de /estudianted/* que lo resuelve solo desde el JWT).
  /// Lo sacamos del perfil una sola vez y lo cacheamos en memoria.
  static Future<int> _matriculaId() async {
    if (_matriculaIdCache != null) return _matriculaIdCache!;
    final response = await ApiClient.instance.get('/estudianted/perfil');
    final id = response.data['data']['perfil']['matricula_id'] as int;
    _matriculaIdCache = id;
    return id;
  }

  /// GET /materiales/temas/:id/quiz
  /// Preguntas sin la respuesta correcta (vista estudiante).
  static Future<List<QuizPregunta>> quizPreguntas(int temaId) async {
    final response = await ApiClient.instance.get(
      '/materiales/temas/$temaId/quiz',
    );
    final preguntas = response.data['data']['preguntas'] as List;
    return preguntas
        .map((e) => QuizPregunta.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /materiales/temas/:id/quiz/mi-resultado?matricula_id=X
  /// Último intento del estudiante para este tema, o null si nunca lo resolvió.
  static Future<IntentoQuiz?> quizMiResultado(int temaId) async {
    final matriculaId = await _matriculaId();
    final response = await ApiClient.instance.get(
      '/materiales/temas/$temaId/quiz/mi-resultado',
      queryParameters: {'matricula_id': matriculaId},
    );
    final intento = response.data['data']['intento'];
    return intento == null
        ? null
        : IntentoQuiz.fromJson(intento as Map<String, dynamic>);
  }

  /// POST /materiales/temas/:id/quiz/responder
  /// Body: { matricula_id, respuestas: [{ quiz_id, respuesta_dada }] }
  static Future<QuizResultado> quizResponder(
    int temaId,
    Map<int, int> respuestasPorPregunta,
  ) async {
    final matriculaId = await _matriculaId();
    final response = await ApiClient.instance.post(
      '/materiales/temas/$temaId/quiz/responder',
      data: {
        'matricula_id': matriculaId,
        'respuestas': respuestasPorPregunta.entries
            .map((e) => {'quiz_id': e.key, 'respuesta_dada': e.value})
            .toList(),
      },
    );
    return QuizResultado.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }
}
