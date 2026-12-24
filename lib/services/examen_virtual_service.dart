import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/examen_virtual.dart';
import '../models/examen_virtual_docente.dart';

class ExamenVirtualService {
  /// POST /examenes/generar-ia-directo
  /// Genera un borrador de preguntas con Gemini IA sin necesidad de evaluación previa.
  static Future<List<PreguntaExamen>> generarIADirecto(
    GenerarExamenIAParams params,
  ) async {
    final response = await ApiClient.instance.post(
      '/examenes/generar-ia-directo',
      data: params.toJson(),
    );
    final lista = response.data['data']['preguntas'] as List;
    return lista
        .map((e) => PreguntaExamen.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /examenes/:evaluacionId/generar-ia
  /// Genera un borrador de preguntas con Gemini IA para una evaluación ya creada.
  static Future<List<PreguntaExamen>> generarIA(
    int evaluacionId,
    GenerarExamenIAParams params,
  ) async {
    final response = await ApiClient.instance.post(
      '/examenes/$evaluacionId/generar-ia',
      data: params.toJson(),
    );
    final lista = response.data['data']['preguntas'] as List;
    return lista
        .map((e) => PreguntaExamen.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /examenes/:evaluacionId/preguntas
  /// Obtiene el banco de preguntas actual de la evaluación.
  static Future<List<PreguntaExamen>> listarPreguntas(int evaluacionId) async {
    final response = await ApiClient.instance.get(
      '/examenes/$evaluacionId/preguntas',
    );
    final lista = response.data['data']['preguntas'] as List;
    return lista
        .map((e) => PreguntaExamen.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// PUT /examenes/:evaluacionId/preguntas
  /// Guarda o actualiza el set completo de preguntas.
  static Future<List<PreguntaExamen>> guardarPreguntas(
    int evaluacionId,
    List<PreguntaExamen> preguntas,
  ) async {
    final response = await ApiClient.instance.put(
      '/examenes/$evaluacionId/preguntas',
      data: {'preguntas': preguntas.map((p) => p.toJson()).toList()},
    );
    final lista = response.data['data']['preguntas'] as List;
    return lista
        .map((e) => PreguntaExamen.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /examenes/:evaluacionId/publicar-virtual
  /// Activa la modalidad virtual con tiempos, intentos y orden aleatorio.
  static Future<void> publicarVirtual(
    int evaluacionId,
    ConfiguracionExamen config,
  ) async {
    await ApiClient.instance.post(
      '/examenes/$evaluacionId/publicar-virtual',
      data: config.toJson(),
    );
  }

  /// POST /examenes/:evaluacionId/desactivar-virtual
  /// Desactiva el modo virtual (vuelve a presencial).
  static Future<void> desactivarVirtual(int evaluacionId) async {
    await ApiClient.instance.post('/examenes/$evaluacionId/desactivar-virtual');
  }

  /// GET /examenes/:evaluacionId/configuracion
  static Future<ConfiguracionExamen> obtenerConfiguracion(
    int evaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/examenes/$evaluacionId/configuracion',
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return ConfiguracionExamen.fromJson(data);
  }

  // ==========================================
  // FLUJO DOCENTE: MONITOREO Y CALIFICACIÓN
  // ==========================================

  /// GET /examenes/:evaluacionId/intentos
  /// Lista los intentos y estudiantes del paralelo para monitoreo del docente.
  static Future<List<IntentoDocenteItem>> listarIntentosDocente(
    int evaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/examenes/$evaluacionId/intentos',
    );
    final lista = (response.data['data']['intentos'] as List?) ?? [];
    return lista
        .map((e) => IntentoDocenteItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Alias de conveniencia para listarIntentosDocente
  static Future<List<IntentoDocenteItem>> listarIntentos(int evaluacionId) =>
      listarIntentosDocente(evaluacionId);

  /// GET /examenes/intentos/:id
  /// Detalle del intento de un alumno con sus respuestas para calificar.
  static Future<DetalleIntentoDocente> obtenerDetalleIntentoDocente(
    int intentoId,
  ) async {
    final response = await ApiClient.instance.get(
      '/examenes/intentos/$intentoId',
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return DetalleIntentoDocente.fromJson(data);
  }

  /// PUT /examenes/respuestas/:id/calificar
  /// Califica puntaje y feedback de una respuesta subjetiva (desarrollo/corta).
  static Future<void> calificarRespuestaManual({
    required int respuestaId,
    required double puntajeObtenido,
    String? retroalimentacion,
  }) async {
    await ApiClient.instance.put(
      '/examenes/respuestas/$respuestaId/calificar',
      data: {
        'puntaje_obtenido': puntajeObtenido,
        'retroalimentacion': ?retroalimentacion,
      },
    );
  }

  /// POST /examenes/intentos/:id/reiniciar
  /// Borra el intento del estudiante para que pueda volver a dar el examen.
  static Future<void> reiniciarIntentoDocente(int intentoId) async {
    await ApiClient.instance.post('/examenes/intentos/$intentoId/reiniciar');
  }

  /// POST /examenes/:evaluacionId/limpiar-intentos
  /// Elimina todos los intentos del examen.
  static Future<Map<String, dynamic>> limpiarTodosIntentosDocente(
    int evaluacionId,
  ) async {
    final response = await ApiClient.instance.post(
      '/examenes/$evaluacionId/limpiar-intentos',
    );
    return (response.data['data'] as Map<String, dynamic>?) ?? {};
  }

  // ==========================================
  // FLUJO DE ESTUDIANTE: RENDIR EXAMEN VIRTUAL
  // ==========================================

  /// POST /examenes/:evaluacionId/iniciar
  /// Inicia o retoma el intento del examen para el estudiante autenticado.
  static Future<IniciarExamenResponse> iniciarIntento(
    int evaluacionId, {
    int? matriculaId,
  }) async {
    final response = await ApiClient.instance.post(
      '/examenes/$evaluacionId/iniciar',
      data: {'matricula_id': ?matriculaId},
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return IniciarExamenResponse.fromJson(data);
  }

  /// PUT /examenes/respuestas/:id
  /// Autosave de la respuesta de una pregunta objetiva o de texto.
  static Future<Map<String, dynamic>> guardarRespuesta({
    required int respuestaId,
    required int intentoId,
    required int preguntaId,
    int? respuestaOpcion,
    String? respuestaTexto,
  }) async {
    final response = await ApiClient.instance.put(
      '/examenes/respuestas/$respuestaId',
      data: {
        'intento_id': intentoId,
        'pregunta_id': preguntaId,
        'respuesta_opcion': ?respuestaOpcion,
        'respuesta_texto': ?respuestaTexto,
      },
    );
    return (response.data['data'] as Map<String, dynamic>?) ?? {};
  }

  /// POST /examenes/respuestas/:id/archivo
  /// Sube un archivo adjunto (imagen o PDF) para preguntas de desarrollo.
  static Future<Map<String, dynamic>> subirArchivoRespuesta({
    required int respuestaId,
    required String filePath,
    required String fileName,
  }) async {
    final formData = FormData.fromMap({
      'archivo': await MultipartFile.fromFile(filePath, filename: fileName),
    });
    final response = await ApiClient.instance.post(
      '/examenes/respuestas/$respuestaId/archivo',
      data: formData,
    );
    return (response.data['data'] as Map<String, dynamic>?) ?? {};
  }

  /// POST /examenes/intentos/:id/entregar
  /// Finaliza y entrega formalmente el examen del estudiante.
  static Future<IntentoExamenEstudiante> entregarIntento(int intentoId) async {
    final response = await ApiClient.instance.post(
      '/examenes/intentos/$intentoId/entregar',
    );
    final data = response.data['data'] as Map<String, dynamic>;
    return IntentoExamenEstudiante.fromJson(data);
  }
}
