// services/inicial_evaluacion_service.dart
import 'api_client.dart';
import '../models/inicial_evaluacion_docente.dart';

class InicialEvaluacionService {
  /// GET /inicial/niveles-logro
  static Future<List<NivelLogro>> getNivelesLogro() async {
    final response = await ApiClient.instance.get('/inicial/niveles-logro');
    final data = response.data['data'] as List?;
    if (data == null) return [];
    return data
        .map((e) => NivelLogro.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /inicial/indicadores
  static Future<List<IndicadorLogro>> getIndicadores({
    int? gradoMateriaId,
    int? gradoId,
    int? periodoEvaluacionId,
  }) async {
    final queryParams = <String, dynamic>{
      'gradoMateriaId': ?gradoMateriaId,
      'gradoId': ?gradoId,
      'periodoEvaluacionId': ?periodoEvaluacionId,
    };

    final response = await ApiClient.instance.get(
      '/inicial/indicadores',
      queryParameters: queryParams,
    );

    final data = response.data['data'] as List?;
    if (data == null) return [];
    return data
        .map((e) => IndicadorLogro.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /inicial/indicadores
  static Future<IndicadorLogro> crearIndicador({
    required int gradoMateriaId,
    required String descripcion,
    int? orden,
    int? periodoEvaluacionId,
  }) async {
    final response = await ApiClient.instance.post(
      '/inicial/indicadores',
      data: {
        'grado_materia_id': gradoMateriaId,
        'descripcion': descripcion.trim(),
        'orden': ?orden,
        'periodo_evaluacion_id': ?periodoEvaluacionId,
      },
    );

    return IndicadorLogro.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// PUT /inicial/indicadores/:id
  static Future<IndicadorLogro> actualizarIndicador(
    int id, {
    String? descripcion,
    int? orden,
  }) async {
    final response = await ApiClient.instance.put(
      '/inicial/indicadores/$id',
      data: {
        if (descripcion != null) 'descripcion': descripcion.trim(),
        'orden': ?orden,
      },
    );

    return IndicadorLogro.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// DELETE /inicial/indicadores/:id
  static Future<void> eliminarIndicador(int id) async {
    await ApiClient.instance.delete('/inicial/indicadores/$id');
  }

  /// GET /inicial/cotejo/paralelo/:paraleloId/periodo/:periodoId
  static Future<MatrizCotejoData> getMatrizCotejo({
    required int paraleloId,
    required int periodoId,
    int? gradoMateriaId,
  }) async {
    final response = await ApiClient.instance.get(
      '/inicial/cotejo/paralelo/$paraleloId/periodo/$periodoId',
      queryParameters: {
        'gradoMateriaId': ?gradoMateriaId,
      },
    );

    return MatrizCotejoData.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST /inicial/cotejo/bulk
  static Future<void> guardarCotejoBulk(
    List<Map<String, dynamic>> registros,
  ) async {
    await ApiClient.instance.post(
      '/inicial/cotejo/bulk',
      data: {'registros': registros},
    );
  }

  /// GET /inicial/informe/paralelo/:paraleloId/periodo/:periodoId
  static Future<List<InformeCualitativo>> getInformesParalelo({
    required int paraleloId,
    required int periodoId,
  }) async {
    final response = await ApiClient.instance.get(
      '/inicial/informe/paralelo/$paraleloId/periodo/$periodoId',
    );

    final data = response.data['data'] as List?;
    if (data == null) return [];
    return data
        .map((e) => InformeCualitativo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /inicial/informe/:matriculaId/:periodoId/generar-ia
  static Future<InformeCualitativo> generarInformeIA({
    required int matriculaId,
    required int periodoId,
    String? observacionesDocente,
  }) async {
    final response = await ApiClient.instance.post(
      '/inicial/informe/$matriculaId/$periodoId/generar-ia',
      data: {
        'observacionesDocente': ?observacionesDocente,
      },
    );

    return InformeCualitativo.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// PUT /inicial/informe/:matriculaId/:periodoId
  static Future<InformeCualitativo> guardarInforme({
    required int matriculaId,
    required int periodoId,
    required String texto,
    String? observacionesDocente,
    String? estado,
  }) async {
    final response = await ApiClient.instance.put(
      '/inicial/informe/$matriculaId/$periodoId',
      data: {
        'texto': texto,
        'observaciones_docente': ?observacionesDocente,
        'estado': estado ?? 'borrador',
      },
    );

    return InformeCualitativo.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST /inicial/informe/:matriculaId/:periodoId/publicar
  static Future<InformeCualitativo> publicarInforme({
    required int matriculaId,
    required int periodoId,
  }) async {
    final response = await ApiClient.instance.post(
      '/inicial/informe/$matriculaId/$periodoId/publicar',
    );

    return InformeCualitativo.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }
}
