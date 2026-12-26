import 'package:dio/dio.dart';
import 'api_client.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';

/// A diferencia de EstudianteService (que usa las rutas /estudianted/...
/// e infiere "mi propia matrícula" en el backend), el padre puede tener
/// varios hijos, así que acá se pega directo a las rutas genéricas
/// /notas/..., /padre/libreta/... e /inicial/... pasando el matricula_id
/// del hijo que corresponda — mismos endpoints que padreNotasService.ts
/// e inicialService.ts en la web.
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

  /// GET /padre/libreta/:matricula_id
  /// Devuelve la estructura oficial de la Libreta Escolar Electrónica
  /// (Inicial, Primaria o Secundaria) + áreas de apoyo complementarias.
  static Future<LibretaEscolarData> libreta(int matriculaId) async {
    final response = await ApiClient.instance.get('/padre/libreta/$matriculaId');
    final raw = response.data['data'] as Map<String, dynamic>;
    return LibretaEscolarData.fromJson(raw);
  }

  /// GET /padre/libreta/:matricula_id/pdf
  /// Descarga los bytes PDF de la Libreta Escolar Electrónica oficial.
  static Future<List<int>> descargarLibretaPdf(int matriculaId) async {
    final response = await ApiClient.instance.get<List<int>>(
      '/padre/libreta/$matriculaId/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  }

  /// GET /notas/calificaciones/matricula/:matricula_id/periodo/:periodo_evaluacion_id
  /// Lista las evaluaciones del trimestre con la nota obtenida.
  static Future<List<CalificacionEvaluacionPadre>> calificacionesDetalle(
    int matriculaId,
    int periodoEvaluacionId,
  ) async {
    final response = await ApiClient.instance.get(
      '/notas/calificaciones/matricula/$matriculaId/periodo/$periodoEvaluacionId',
    );
    final rawList = response.data['data']?['calificaciones'] as List? ?? const [];
    return rawList
        .whereType<Map>()
        .map((e) => CalificacionEvaluacionPadre.fromJson(Map<String, dynamic>.from(e)))
        .where((c) => c.visibleParaPadres != false)
        .toList();
  }

  /// GET /inicial/cotejo/estudiante/:matricula_id/periodo/:periodo_id
  /// Indicadores cualitativos de Educación Inicial del trimestre.
  static Future<List<CotejoInicialItem>> cotejoInicial(
    int matriculaId,
    int periodoId,
  ) async {
    final response = await ApiClient.instance.get(
      '/inicial/cotejo/estudiante/$matriculaId/periodo/$periodoId',
    );
    final rawList = response.data['data'] as List? ?? const [];
    return rawList
        .whereType<Map>()
        .map((e) => CotejoInicialItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// GET /inicial/informe/:matricula_id/:periodo_id
  /// Informe cualitativo narrativo del trimestre para Educación Inicial.
  static Future<InformeCualitativoInicial?> informeInicial(
    int matriculaId,
    int periodoId,
  ) async {
    try {
      final response = await ApiClient.instance.get(
        '/inicial/informe/$matriculaId/$periodoId',
      );
      final raw = response.data['data'];
      if (raw is! Map) return null;
      return InformeCualitativoInicial.fromJson(Map<String, dynamic>.from(raw));
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }
}
