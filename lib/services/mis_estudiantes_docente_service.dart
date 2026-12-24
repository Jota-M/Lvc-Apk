// lib/services/mis_estudiantes_docente_service.dart
import 'api_client.dart';
import '../models/mis_estudiantes_docente.dart';

class MisEstudiantesDocenteService {
  static Future<MisEstudiantesResponse> listar({
    int page = 1,
    int limit = 12,
    String? search,
    int? gradoId,
    int? paraleloId,
    int? asignacionId,
  }) async {
    final queryParams = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (gradoId != null) {
      queryParams['grado_id'] = gradoId;
    }
    if (paraleloId != null) {
      queryParams['paralelo_id'] = paraleloId;
    }
    if (asignacionId != null) {
      queryParams['asignacion_id'] = asignacionId;
    }

    final response = await ApiClient.instance.get(
      '/docentes/mis-estudiantes',
      queryParameters: queryParams,
    );

    return MisEstudiantesResponse.fromJson(
        response.data['data'] as Map<String, dynamic>);
  }

  static Future<EstudianteDetalleDocente> obtenerPorId(int id) async {
    final response =
        await ApiClient.instance.get('/docentes/mis-estudiantes/$id');
    final estudianteJson =
        response.data['data']['estudiante'] as Map<String, dynamic>;
    return EstudianteDetalleDocente.fromJson(estudianteJson);
  }
}
