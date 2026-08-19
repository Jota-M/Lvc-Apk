import 'dart:io';
import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/padre_asistencia.dart';

/// Todas las rutas acá son las genéricas de asistenciaRoutes.js — el
/// padre pasa siempre el matricula_id / estudiante_id del hijo, igual
/// que hace padreAsistenciaService.ts en la web (no hay rutas propias
/// "/padred/asistencia" como sí existen para el estudiante).
class PadreAsistenciaService {
  /// GET /asistencia/reporte?matricula_id=X
  /// Requiere permiso asistencia.reporte. Devuelve el array crudo por
  /// materia; el agregado (totales + en_riesgo) se arma en el modelo,
  /// igual que en padreAsistenciaService.ts.
  static Future<ResumenAsistenciaHijo> resumen(
      int matriculaId, {
        String? fechaInicio,
        String? fechaFin,
      }) async {
    final response = await ApiClient.instance.get(
      '/asistencia/reporte',
      queryParameters: {
        'matricula_id': matriculaId,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio,
        if (fechaFin != null) 'fecha_fin': fechaFin,
      },
    );
    final reporte = response.data['data']['reporte'] as List;
    return ResumenAsistenciaHijo.fromReporte(reporte);
  }

  /// GET /asistencia?matricula_id=X&page=&limit=&...
  /// Requiere permiso asistencia.leer.
  static Future<HistorialAsistenciaResponse> historial({
    required int matriculaId,
    int page = 1,
    int limit = 15,
    int? asignacionDocenteId,
    String? fechaInicio,
    String? fechaFin,
    String? estado,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia',
      queryParameters: {
        'matricula_id': matriculaId,
        'page': page,
        'limit': limit,
        if (asignacionDocenteId != null) 'asignacion_docente_id': asignacionDocenteId,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio,
        if (fechaFin != null) 'fecha_fin': fechaFin,
        if (estado != null) 'estado': estado,
      },
    );
    final data = response.data['data'];
    final asistencias = (data['asistencias'] as List)
        .map((e) => AsistenciaHijoItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return HistorialAsistenciaResponse(
      asistencias: asistencias,
      paginacion: Paginacion.fromJson(data['paginacion'] as Map<String, dynamic>),
    );
  }

  /// GET /asistencia/permisos?estudiante_id=X&page=&limit=&...
  /// Requiere permiso solicitud_permiso.leer.
  static Future<PermisosHijoResponse> permisos({
    required int estudianteId,
    int page = 1,
    int limit = 10,
    String? estado,
    String? fechaInicio,
    String? fechaFin,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia/permisos',
      queryParameters: {
        'estudiante_id': estudianteId,
        'page': page,
        'limit': limit,
        if (estado != null) 'estado': estado,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio,
        if (fechaFin != null) 'fecha_fin': fechaFin,
      },
    );
    final data = response.data['data'];
    final solicitudes = (data['solicitudes'] as List)
        .map((e) => SolicitudPermisoHijo.fromJson(e as Map<String, dynamic>))
        .toList();
    return PermisosHijoResponse(
      solicitudes: solicitudes,
      paginacion: Paginacion.fromJson(data['paginacion'] as Map<String, dynamic>),
    );
  }

  /// GET /asistencia/permisos/:id + GET /asistencia/permisos/:id/historial
  /// en paralelo, igual que getDetallePermiso() en la web.
  static Future<(SolicitudPermisoHijo, List<HistorialPermisoItem>)> detallePermiso(int id) async {
    final results = await Future.wait([
      ApiClient.instance.get('/asistencia/permisos/$id'),
      ApiClient.instance.get('/asistencia/permisos/$id/historial'),
    ]);
    final solicitud = SolicitudPermisoHijo.fromJson(
      results[0].data['data']['solicitud'] as Map<String, dynamic>,
    );
    final historial = (results[1].data['data']['historial'] as List)
        .map((e) => HistorialPermisoItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return (solicitud, historial);
  }

  /// POST /asistencia/permisos
  /// Requiere permiso solicitud_permiso.crear. Sin archivo se manda
  /// JSON puro (igual que en la web: mandar FormData sin multer
  /// configurado del lado esperado rompe el parseo en Express).
  static Future<void> crearPermiso(CrearPermisoDTO dto, {File? archivo}) async {
    if (archivo != null) {
      final formData = FormData.fromMap({
        ...dto.toJson(),
        'archivo': await MultipartFile.fromFile(archivo.path),
      });
      await ApiClient.instance.post('/asistencia/permisos', data: formData);
    } else {
      await ApiClient.instance.post('/asistencia/permisos', data: dto.toJson());
    }
  }

  /// PATCH /padre/permisos/:id/cancelar
  /// Ruta específica del padre (no la genérica /asistencia/permisos/:id/estado,
  /// que es exclusiva de docentes/admins) — requiere solicitud_permiso.crear.
  static Future<void> cancelarPermiso(int id) async {
    await ApiClient.instance.patch('/padre/permisos/$id/cancelar');
  }
}