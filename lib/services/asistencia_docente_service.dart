// services/asistencia_docente_service.dart
import 'api_client.dart';
import '../models/asistencia_docente.dart';

class AsistenciaDocenteService {
  /// GET /asistencia/mis-asignaciones?fecha=YYYY-MM-DD&solo_del_dia=true|false
  /// El docente autenticado ve sus materias del día con el resumen de marcado.
  static Future<List<AsignacionDocente>> misAsignaciones({
    String? fecha,
    bool soloDelDia = false,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia/mis-asignaciones',
      queryParameters: {
        'fecha': ?fecha,
        'solo_del_dia': soloDelDia ? 'true' : 'false',
      },
    );
    final asignaciones = response.data['data']['asignaciones'] as List;
    return asignaciones
        .map((e) => AsignacionDocente.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /asistencia/lista-dia?asignacion_docente_id=X&fecha=Y
  /// Lista de estudiantes del paralelo con su estado del día (si ya fue marcado).
  static Future<ListaDiaResponse> listaDia({
    required int asignacionDocenteId,
    required String fecha,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia/lista-dia',
      queryParameters: {
        'asignacion_docente_id': asignacionDocenteId,
        'fecha': fecha,
      },
    );
    return ListaDiaResponse.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// POST /asistencia/masivo
  /// Registra/actualiza la asistencia de toda la lista en un solo request.
  static Future<void> registrarMasivo({
    required int asignacionDocenteId,
    required String fecha,
    required List<RegistroMasivoItem> registros,
  }) async {
    await ApiClient.instance.post(
      '/asistencia/masivo',
      data: {
        'asignacion_docente_id': asignacionDocenteId,
        'fecha': fecha,
        'dispositivo': 'movil',
        'registros': registros.map((r) => r.toJson()).toList(),
      },
    );
  }

  /// GET /asistencia/reporte-clase?asignacion_docente_id=X
  /// Resumen agregado + detalle por estudiante para toda la materia/paralelo.
  static Future<ReporteClase> reporteClase(int asignacionDocenteId) async {
    final response = await ApiClient.instance.get(
      '/asistencia/reporte-clase',
      queryParameters: {'asignacion_docente_id': asignacionDocenteId},
    );
    return ReporteClase.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// GET /asistencia?matricula_id=X&asignacion_docente_id=Y&limit=60
  /// Historial de registros de un estudiante para esta materia (para corregir).
  static Future<List<AsistenciaRegistro>> historialEstudiante({
    required int matriculaId,
    required int asignacionDocenteId,
    int limit = 60,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia',
      queryParameters: {
        'matricula_id': matriculaId,
        'asignacion_docente_id': asignacionDocenteId,
        'limit': limit,
      },
    );
    final asistencias = response.data['data']['asistencias'] as List;
    return asistencias
        .map((e) => AsistenciaRegistro.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /asistencia?asignacion_docente_id=X&fecha_inicio=Y&fecha_fin=Z&limit=1000
  /// Registros de asistencia de toda la clase en un rango de fechas (vista semanal).
  static Future<List<AsistenciaRegistro>> listarRango({
    required int asignacionDocenteId,
    required String fechaInicio,
    required String fechaFin,
    int limit = 1000,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia',
      queryParameters: {
        'asignacion_docente_id': asignacionDocenteId,
        'fecha_inicio': fechaInicio,
        'fecha_fin': fechaFin,
        'limit': limit,
      },
    );
    final asistencias = (response.data['data']['asistencias'] as List?) ?? [];
    return asistencias
        .map((e) => AsistenciaRegistro.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /asistencia
  /// Registra la asistencia individual de un estudiante (usado desde la sábana semanal).
  static Future<void> registrarIndividual({
    required int matriculaId,
    required int asignacionDocenteId,
    required String fecha,
    required EstadoAsistencia estado,
    String? observaciones,
  }) async {
    await ApiClient.instance.post(
      '/asistencia',
      data: {
        'matricula_id': matriculaId,
        'asignacion_docente_id': asignacionDocenteId,
        'fecha': fecha,
        'estado': estado.valor,
        'dispositivo': 'movil',
        'observaciones': ?observaciones,
      },
    );
  }

  /// PATCH /asistencia/:id/corregir
  /// Corrige un registro de asistencia ya guardado.
  static Future<void> corregir({
    required int id,
    required EstadoAsistencia estado,
    String? justificacion,
    String? observaciones,
  }) async {
    await ApiClient.instance.patch(
      '/asistencia/$id/corregir',
      data: {
        'estado': estado.valor,
        'justificacion': ?justificacion,
        'observaciones': ?observaciones,
      },
    );
  }

  /// GET /asistencia/permisos?asignacion_docente_id=X&estado=pendiente
  static Future<List<SolicitudPermiso>> permisos({
    int? asignacionDocenteId,
    String estado = 'pendiente',
    int limit = 50,
  }) async {
    final response = await ApiClient.instance.get(
      '/asistencia/permisos',
      queryParameters: {
        'asignacion_docente_id': ?asignacionDocenteId,
        'estado': estado,
        'limit': limit,
      },
    );
    final solicitudes = response.data['data']['solicitudes'] as List;
    return solicitudes
        .map((e) => SolicitudPermiso.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// PATCH /asistencia/permisos/:id/estado
  /// Aprobar o rechazar una solicitud de permiso.
  static Future<void> cambiarEstadoPermiso({
    required int id,
    required String estado, // 'aprobada' | 'rechazada' | 'cancelada'
    String? motivoRechazo,
  }) async {
    await ApiClient.instance.patch(
      '/asistencia/permisos/$id/estado',
      data: {'estado': estado, 'motivo_rechazo': ?motivoRechazo},
    );
  }
}
