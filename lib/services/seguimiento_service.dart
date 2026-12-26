import 'api_client.dart';
import '../models/seguimiento.dart';

/// Observaciones de comportamiento/conducta que los docentes registran
/// en clase y le llegan al padre. Mismas rutas que usa el panel web
/// (/dashboard/padre/seguimiento) — /api/seguimiento/padre/* y
/// /api/seguimiento/acuse.
class SeguimientoService {
  /// GET /seguimiento/padre/resumen?padre_familia_id=&periodo_academico_id=
  static Future<List<ResumenHijoSeguimiento>> resumenPadre({
    required int padreFamiliaId,
    int? periodoAcademicoId,
  }) async {
    final response = await ApiClient.instance.get(
      '/seguimiento/padre/resumen',
      queryParameters: {
        'padre_familia_id': padreFamiliaId,
        'periodo_academico_id': ?periodoAcademicoId,
      },
    );
    final resumen = response.data['data']['resumen'] as List;
    return resumen
        .map((e) => ResumenHijoSeguimiento.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /seguimiento/padre/observaciones-hijo?matricula_id=&padre_familia_id=&periodo_academico_id=
  static Future<ObservacionesHijoResponse> observacionesHijo({
    required int matriculaId,
    int? padreFamiliaId,
    int? periodoAcademicoId,
  }) async {
    final response = await ApiClient.instance.get(
      '/seguimiento/padre/observaciones-hijo',
      queryParameters: {
        'matricula_id': matriculaId,
        'padre_familia_id': ?padreFamiliaId,
        'periodo_academico_id': ?periodoAcademicoId,
      },
    );
    return ObservacionesHijoResponse.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST /seguimiento/acuse — el padre confirma que leyó la observación,
  /// con comentario opcional para el docente.
  static Future<void> acusarRecibo({
    required int observacionPedagogicaId,
    int? padreFamiliaId,
    String? comentario,
  }) async {
    await ApiClient.instance.post(
      '/seguimiento/acuse',
      data: {
        'observacion_pedagogica_id': observacionPedagogicaId,
        if (padreFamiliaId != null && padreFamiliaId > 0)
          'padre_familia_id': padreFamiliaId,
        if (comentario != null && comentario.trim().isNotEmpty)
          'comentario_padre': comentario.trim(),
      },
    );
  }
}
