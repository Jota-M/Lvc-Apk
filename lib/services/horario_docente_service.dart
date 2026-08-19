// services/horario_docente_service.dart
import 'api_client.dart';
import '../models/horario_docente.dart';

class HorarioDocenteService {
  /// GET /horarios/docente/:docente_id?periodo_academico_id=X&estado=publicado
  static Future<List<CeldaHorario>> horarioDocente({
    required int docenteId,
    required int periodoAcademicoId,
    String estado = 'publicado',
  }) async {
    final response = await ApiClient.instance.get(
      '/horarios/docente/$docenteId',
      queryParameters: {
        'periodo_academico_id': periodoAcademicoId,
        'estado': estado,
      },
    );
    final detalle = response.data['data']['detalle'] as List;
    return detalle.map((e) => CeldaHorario.fromJson(e as Map<String, dynamic>)).toList();
  }
}