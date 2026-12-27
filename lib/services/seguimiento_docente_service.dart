// lib/services/seguimiento_docente_service.dart
import 'package:dio/dio.dart';
import '../models/seguimiento_docente.dart';
import 'api_client.dart';

/// Servicio del módulo de Seguimiento Pedagógico para Docentes.
/// Mismas rutas que `seguimientoPedagogicoService.ts` en el cliente web.
class SeguimientoDocenteService {
  static Future<List<CategoriaObservacion>> getCategorias() async {
    final res = await ApiClient.instance.get('/seguimiento/categorias');
    final lista = (res.data['data']['categorias'] as List?) ?? [];
    return lista
        .map((e) => CategoriaObservacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<PlantillaObservacion>> getPlantillas({
    int? categoriaId,
  }) async {
    final res = await ApiClient.instance.get(
      '/seguimiento/plantillas',
      queryParameters: {
        'categoria_id': ?categoriaId,
      },
    );
    final lista = (res.data['data']['plantillas'] as List?) ?? [];
    return lista
        .map((e) => PlantillaObservacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<ResumenEstudianteAsignacion>> getResumenPorAsignacion({
    required int asignacionDocenteId,
    int? periodoAcademicoId,
  }) async {
    final res = await ApiClient.instance.get(
      '/seguimiento/resumen-asignacion',
      queryParameters: {
        'asignacion_docente_id': asignacionDocenteId,
        'periodo_academico_id': ?periodoAcademicoId,
      },
    );
    final lista = (res.data['data']['resumen'] as List?) ?? [];
    return lista
        .map((e) =>
            ResumenEstudianteAsignacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<List<LineaTiempoItem>> getLineaTiempo({
    required int matriculaId,
    int? periodoAcademicoId,
    int? categoriaId,
    String? nivelRelevancia,
  }) async {
    final res = await ApiClient.instance.get(
      '/seguimiento/linea-tiempo',
      queryParameters: {
        'matricula_id': matriculaId,
        'periodo_academico_id': ?periodoAcademicoId,
        'categoria_id': ?categoriaId,
        'nivel_relevancia': ?nivelRelevancia,
      },
    );
    final lista = (res.data['data']['observaciones'] as List?) ?? [];
    return lista
        .map((e) => LineaTiempoItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<({String message, ResultadoNotificacionWhatsApp? whatsapp})>
      crear(CrearObservacionDto dto) async {
    final res = await ApiClient.instance.post(
      '/seguimiento/observaciones',
      data: dto.toJson(),
    );
    final body = res.data as Map<String, dynamic>;
    final data = body['data'] as Map<String, dynamic>? ?? {};
    final waJson = data['whatsapp'];
    return (
      message: body['message']?.toString() ??
          'Observación registrada exitosamente',
      whatsapp: waJson is Map<String, dynamic>
          ? ResultadoNotificacionWhatsApp.fromJson(
              waJson,
              fallbackMessage: body['message']?.toString(),
            )
          : null,
    );
  }

  static Future<void> cambiarVisibilidad(
    int id, {
    required bool visibleParaPadre,
  }) async {
    await ApiClient.instance.patch(
      '/seguimiento/observaciones/$id/visibilidad',
      data: {'visible_para_padre': visibleParaPadre},
    );
  }

  static Future<void> eliminar(int id) async {
    await ApiClient.instance.delete('/seguimiento/observaciones/$id');
  }

  static Future<List<PadreWhatsAppInfo>> obtenerPadresWhatsApp(
    int matriculaId,
  ) async {
    final res = await ApiClient.instance
        .get('/seguimiento/matricula/$matriculaId/padres-whatsapp');
    final lista = (res.data['data']['padres'] as List?) ?? [];
    return lista
        .map((e) => PadreWhatsAppInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<ResultadoNotificacionWhatsApp> notificarWhatsApp(
    int observacionId, {
    List<int>? padreIds,
    String? mensajeAdicional,
    bool publicarParaPadre = false,
  }) async {
    try {
      final res = await ApiClient.instance.post(
        '/seguimiento/observaciones/$observacionId/notificar-whatsapp',
        data: {
          if (padreIds != null && padreIds.isNotEmpty) 'padre_ids': padreIds,
          if (mensajeAdicional != null && mensajeAdicional.trim().isNotEmpty)
            'mensaje_adicional': mensajeAdicional.trim(),
          'publicar_para_padre': publicarParaPadre,
        },
      );
      final body = res.data as Map<String, dynamic>;
      final data = body['data'] as Map<String, dynamic>? ?? {};
      return ResultadoNotificacionWhatsApp.fromJson(
        data,
        fallbackMessage: body['message']?.toString(),
      );
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Map<String, dynamic>) {
        final data = body['data'];
        if (data is Map<String, dynamic> && data.containsKey('resultados')) {
          return ResultadoNotificacionWhatsApp.fromJson(
            data,
            fallbackMessage: body['message']?.toString(),
          );
        }
        throw Exception(
          body['message']?.toString() ?? 'Error al enviar por WhatsApp',
        );
      }
      rethrow;
    }
  }
}
