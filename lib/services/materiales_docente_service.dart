// lib/services/materiales_docente_service.dart
import 'dart:convert';
import 'package:dio/dio.dart' as dio;
import 'api_client.dart';
import '../models/materiales_docente.dart';
import '../utils/date_utils.dart';

class MaterialesDocenteService {
  /// GET /materiales/tipos
  /// Catálogo de tipos de material (PDF, Video, Presentación, etc.)
  static Future<List<TipoMaterial>> getTipos() async {
    final response = await ApiClient.instance.get('/materiales/tipos');
    final tiposRaw = response.data['data']['tipos'] as List? ?? [];
    return tiposRaw.map((e) => TipoMaterial.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /materiales
  /// Lista paginada y filtrada de materiales para una asignación docente.
  static Future<MaterialesPaginadosResponse> getMateriales({
    required int asignacionDocenteId,
    int? tipoMaterialId,
    int? temaId,
    bool? soloPublicados,
    bool? esDestacado,
    int page = 1,
    int limit = 30,
  }) async {
    final query = <String, dynamic>{
      'asignacion_docente_id': asignacionDocenteId,
      'page': page,
      'limit': limit,
    };
    if (tipoMaterialId != null) query['tipo_material_id'] = tipoMaterialId;
    if (temaId != null) query['tema_id'] = temaId;
    if (soloPublicados != null) query['solo_publicados'] = soloPublicados;
    if (esDestacado != null) query['es_destacado'] = esDestacado;

    final response = await ApiClient.instance.get('/materiales', queryParameters: query);
    final data = response.data['data'] as Map<String, dynamic>? ?? {};
    return MaterialesPaginadosResponse.fromJson(data);
  }

  /// GET /materiales/:id
  /// Detalle de un material con sus temas asociados.
  static Future<MaterialDocenteItem> getMaterialDetalle(int id) async {
    final response = await ApiClient.instance.get('/materiales/$id');
    final data = response.data['data'] as Map<String, dynamic>;
    final materialMap = Map<String, dynamic>.from(data['material'] as Map<String, dynamic>);
    if (data['temas'] != null) {
      materialMap['temas'] = data['temas'];
    }
    return MaterialDocenteItem.fromJson(materialMap);
  }

  /// POST /materiales
  /// Carga de nuevo material: ya sea enlace externo o archivo físico multipart.
  static Future<MaterialDocenteItem> subirMaterial(CrearMaterialParams params) async {
    final temasJson = jsonEncode(
      params.temasIds.map((id) => {'tema_id': id, 'es_principal': false, 'orden': 0}).toList(),
    );

    if (params.esEnlaceExterno) {
      final body = <String, dynamic>{
        'asignacion_docente_id': params.asignacionDocenteId,
        'tipo_material_id': params.tipoMaterialId,
        'titulo': params.titulo,
        if (params.descripcion != null && params.descripcion!.isNotEmpty) 'descripcion': params.descripcion,
        'es_enlace_externo': true,
        'url_externa': params.urlExterna,
        'visible_para_estudiantes': params.visibleParaEstudiantes,
        'es_destacado': params.esDestacado,
        'requiere_descarga': params.requiereDescarga,
        if (params.fechaPublicacion != null) 'fecha_publicacion': params.fechaPublicacion!.toIso8601String(),
        'temas': temasJson,
      };

      final response = await ApiClient.instance.post('/materiales', data: body);
      final data = response.data['data'] as Map<String, dynamic>;
      final matData = data['material'] ?? data;
      return MaterialDocenteItem.fromJson(matData as Map<String, dynamic>);
    } else {
      // Subida física mediante multipart/form-data
      final formDataMap = <String, dynamic>{
        'asignacion_docente_id': params.asignacionDocenteId.toString(),
        'tipo_material_id': params.tipoMaterialId.toString(),
        'titulo': params.titulo,
        if (params.descripcion != null && params.descripcion!.isNotEmpty) 'descripcion': params.descripcion,
        'es_enlace_externo': 'false',
        'visible_para_estudiantes': params.visibleParaEstudiantes.toString(),
        'es_destacado': params.esDestacado.toString(),
        'requiere_descarga': params.requiereDescarga.toString(),
        if (params.fechaPublicacion != null) 'fecha_publicacion': params.fechaPublicacion!.toIso8601String(),
        'temas': temasJson,
      };

      if (params.archivoPath != null && params.archivoPath!.isNotEmpty) {
        formDataMap['archivo'] = await dio.MultipartFile.fromFile(
          params.archivoPath!,
          filename: params.nombreArchivo,
        );
      }

      final formData = dio.FormData.fromMap(formDataMap);
      final response = await ApiClient.instance.post('/materiales', data: formData);
      final data = response.data['data'] as Map<String, dynamic>;
      final matData = data['material'] ?? data;
      return MaterialDocenteItem.fromJson(matData as Map<String, dynamic>);
    }
  }

  /// PUT /materiales/:id
  /// Actualiza metadatos de un material existente.
  static Future<MaterialDocenteItem> actualizarMaterial(
    int id, {
    String? titulo,
    String? descripcion,
    bool? visibleParaEstudiantes,
    bool? esDestacado,
    bool? requiereDescarga,
    DateTime? fechaPublicacion,
  }) async {
    final body = <String, dynamic>{};
    if (titulo != null) body['titulo'] = titulo;
    if (descripcion != null) body['descripcion'] = descripcion;
    if (visibleParaEstudiantes != null) {
      body['visible_para_estudiantes'] = visibleParaEstudiantes;
    }
    if (esDestacado != null) body['es_destacado'] = esDestacado;
    if (requiereDescarga != null) body['requiere_descarga'] = requiereDescarga;
    if (fechaPublicacion != null) {
      body['fecha_publicacion'] = fechaPublicacion.toIso8601String();
    }

    final response = await ApiClient.instance.put('/materiales/$id', data: body);
    final data = response.data['data'] as Map<String, dynamic>;
    final matData = data['material'] ?? data;
    return MaterialDocenteItem.fromJson(matData as Map<String, dynamic>);
  }

  /// DELETE /materiales/:id
  /// Eliminación lógica de un material (soft-delete).
  static Future<void> eliminarMaterial(int id) async {
    await ApiClient.instance.delete('/materiales/$id');
  }

  /// PATCH /materiales/:id/publicar
  /// Publica o programa la publicación de un material.
  static Future<void> publicarMaterial(int id, {DateTime? fechaPublicacion}) async {
    await ApiClient.instance.patch(
      '/materiales/$id/publicar',
      data: {
        'fecha_publicacion': (fechaPublicacion ?? DateUtilsBolivia.now()).toIso8601String(),
      },
    );
  }

  /// GET /materiales/:id/comentarios
  /// Lista los comentarios y dudas académicas del material con sus respuestas.
  static Future<List<ComentarioMaterial>> getComentarios(int materialId, {bool soloDudas = false}) async {
    final response = await ApiClient.instance.get(
      '/materiales/$materialId/comentarios',
      queryParameters: {if (soloDudas) 'solo_dudas': 'true'},
    );
    final lista = response.data['data']['comentarios'] as List? ?? [];
    return lista.map((e) => ComentarioMaterial.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /materiales/:id/comentarios
  /// Publica un comentario o respuesta a una duda académica.
  static Future<ComentarioMaterial> crearComentario(
    int materialId, {
    required String contenido,
    int? comentarioPadreId,
    bool esDuda = false,
  }) async {
    final body = <String, dynamic>{
      'contenido': contenido,
      'es_duda': esDuda,
    };
    if (comentarioPadreId != null) {
      body['comentario_padre_id'] = comentarioPadreId;
    }
    final response = await ApiClient.instance.post(
      '/materiales/$materialId/comentarios',
      data: body,
    );
    final data = response.data['data']['comentario'] as Map<String, dynamic>;
    return ComentarioMaterial.fromJson(data);
  }

  /// PATCH /materiales/:id/comentarios/:comentario_id/resolver
  /// Marca una duda académica como resuelta.
  static Future<void> resolverDuda(int materialId, int comentarioId) async {
    await ApiClient.instance.patch('/materiales/$materialId/comentarios/$comentarioId/resolver');
  }

  /// GET /materiales/:id/estadisticas
  /// Estadísticas de uso y visualización del material.
  static Future<EstadisticasMaterial> getEstadisticas(int materialId) async {
    try {
      final response = await ApiClient.instance.get('/materiales/$materialId/estadisticas');
      final data = response.data['data']['estadisticas'] as Map<String, dynamic>? ?? {};
      return EstadisticasMaterial.fromJson(data);
    } catch (_) {
      return const EstadisticasMaterial();
    }
  }
}
