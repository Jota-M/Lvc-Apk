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

class EstudianteService {
  static Future<EstudiantePerfil> perfil() async {
    final response = await ApiClient.instance.get('/estudianted/perfil');
    return EstudiantePerfil.fromJson(response.data['data']['perfil']);
  }

  /// GET /estudianted/periodos-evaluacion
  /// Trimestres del período académico activo del estudiante.
  static Future<List<PeriodoEvaluacion>> periodosEvaluacion() async {
    final response = await ApiClient.instance.get('/estudianted/periodos-evaluacion');
    final periodos = response.data['data']['periodos'] as List;
    return periodos.map((e) => PeriodoEvaluacion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /estudianted/notas/boletin/:periodo_evaluacion_id
  /// Boletín del trimestre: todas las materias con nota final y Ser/Saber/Hacer.
  static Future<List<BoletinItem>> boletin(int periodoEvaluacionId) async {
    final response = await ApiClient.instance.get('/estudianted/notas/boletin/$periodoEvaluacionId');
    final boletin = response.data['data']['boletin'] as List;
    return boletin.map((e) => BoletinItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /estudianted/notas/:grado_materia_id/:periodo_evaluacion_id
  /// Detalle de una materia: dimensiones + evaluaciones + nota final.
  static Future<NotasPorMateria> notasPorMateria(
      int gradoMateriaId,
      int periodoEvaluacionId,
      ) async {
    final response =
    await ApiClient.instance.get('/estudianted/notas/$gradoMateriaId/$periodoEvaluacionId');
    return NotasPorMateria.fromJson(response.data['data'] as Map<String, dynamic>);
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
        if (asignacionDocenteId != null) 'asignacion_docente_id': asignacionDocenteId,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio,
        if (fechaFin != null) 'fecha_fin': fechaFin,
      },
    );
    final reporte = response.data['data']['reporte'] as List;
    return reporte.map((e) => ReporteAsistenciaMateria.fromJson(e as Map<String, dynamic>)).toList();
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
        if (asignacionDocenteId != null) 'asignacion_docente_id': asignacionDocenteId,
        if (fechaInicio != null) 'fecha_inicio': fechaInicio,
        if (fechaFin != null) 'fecha_fin': fechaFin,
      },
    );
    final detalle = response.data['data']['detalle'] as List;
    return detalle.map((e) => AsistenciaDetalleItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /estudianted/horario
  /// Horario semanal del estudiante. Devuelve null si el horario del
  /// paralelo todavía no fue publicado (el backend responde 404 en ese caso).
  static Future<HorarioEstudiante?> horario() async {
    try {
      final response = await ApiClient.instance.get('/estudianted/horario');
      return HorarioEstudiante.fromJson(response.data['data']['horario'] as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// GET /estudianted/mis-materias
  /// Todas las materias del estudiante con resumen (materiales, progreso,
  /// nota final y asistencia). Query opcional: filtra por trimestre.
  static Future<List<MateriaResumen>> misMaterias({int? periodoEvaluacionId}) async {
    try {
      final response = await ApiClient.instance.get(
        '/estudianted/mis-materias',
        queryParameters: {
          if (periodoEvaluacionId != null) 'periodo_evaluacion_id': periodoEvaluacionId,
        },
      );
      final materias = response.data['data']['materias'] as List;
      return materias.map((e) => MateriaResumen.fromJson(e as Map<String, dynamic>)).toList();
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
  static Future<TareasResponse> tareas({int? periodoEvaluacionId, String? estado}) async {
    final response = await ApiClient.instance.get(
      '/estudianted/tareas',
      queryParameters: {
        if (periodoEvaluacionId != null) 'periodo_evaluacion_id': periodoEvaluacionId,
        if (estado != null) 'estado': estado,
      },
    );
    return TareasResponse.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}