import 'api_client.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';

/// A diferencia de EstudianteService (que usa las rutas /estudianted/...
/// e infiere "mi propia matrícula" en el backend), el padre puede tener
/// varios hijos, así que acá se pega directo a las rutas genéricas
/// /notas/... pasando el matricula_id del hijo que corresponda —
/// mismo endpoint que usa padreNotasService.ts en la web.
class PadreNotasService {
  /// GET /notas/periodos?periodo_academico_id=X&activo=true
  static Future<List<PeriodoEvaluacion>> periodosEvaluacion(int periodoAcademicoId) async {
    final response = await ApiClient.instance.get(
      '/notas/periodos',
      queryParameters: {'periodo_academico_id': periodoAcademicoId, 'activo': true},
    );
    final periodos = response.data['data']['periodos'] as List;
    return periodos.map((e) => PeriodoEvaluacion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /notas/boletin/:matricula_id/:periodo_evaluacion_id
  static Future<List<BoletinItem>> boletin(int matriculaId, int periodoEvaluacionId) async {
    final response = await ApiClient.instance.get('/notas/boletin/$matriculaId/$periodoEvaluacionId');
    final boletin = response.data['data']['boletin'] as List;
    return boletin.map((e) => BoletinItem.fromJson(e as Map<String, dynamic>)).toList();
  }
}