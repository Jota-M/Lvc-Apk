import 'api_client.dart';
import '../models/padre_tareas.dart';

/// Mismas rutas genéricas que usa padreTareasService.ts / DetalleEvaluacion.tsx
/// en la web — el padre no tiene rutas propias "/padred/tareas", se pega
/// directo a /notas/... pasando el matricula_id / evaluacion_id que
/// corresponda (el backend valida que la matrícula sea de un hijo suyo).
class PadreTareasService {
  /// GET /notas/tareas/:matricula_id?periodo_evaluacion_id=X
  /// Requiere permiso notas.leer. El filtro por estado/materia/búsqueda
  /// se hace en cliente (igual que useTareasHijo en la web) para no
  /// disparar un request por cada cambio de filtro.
  static Future<TareasHijoResponse> tareas({
    required int matriculaId,
    int? periodoEvaluacionId,
  }) async {
    final response = await ApiClient.instance.get(
      '/notas/tareas/$matriculaId',
      queryParameters: {
        if (periodoEvaluacionId != null) 'periodo_evaluacion_id': periodoEvaluacionId,
      },
    );
    final data = response.data['data'];
    final tareas = (data['tareas'] as List)
        .map((e) => TareaHijo.fromJson(e as Map<String, dynamic>))
        .toList();
    return TareasHijoResponse(
      tareas: tareas,
      resumen: ResumenTareas.fromJson(data['resumen'] as Map<String, dynamic>),
    );
  }

  /// GET /notas/evaluaciones/:id + GET /notas/evaluaciones/:id/rubrica en
  /// paralelo, igual que hace DetalleEvaluacion.tsx al abrir el detalle.
  /// La rúbrica puede no existir (evaluación sin rúbrica configurada);
  /// en ese caso el backend devuelve un array vacío.
  static Future<DetalleEvaluacionCompleto> detalleEvaluacion(int evaluacionId) async {
    try {
      final results = await Future.wait([
        ApiClient.instance.get('/notas/evaluaciones/$evaluacionId'),
        ApiClient.instance.get('/notas/evaluaciones/$evaluacionId/rubrica'),
      ]);
      final ev = results[0].data['data']['evaluacion'] as Map<String, dynamic>;
      final criterios = ((results[1].data['data']['criterios'] as List?) ?? [])
          .map((e) => CriterioRubrica.fromJson(e as Map<String, dynamic>))
          .toList();
      return DetalleEvaluacionCompleto(
        fotoUrl: ev['foto_url'],
        pdfUrl: ev['pdf_url'],
        pdfNombre: ev['pdf_nombre'],
        instrucciones: ev['instrucciones'],
        descripcion: ev['descripcion'],
        rubrica: criterios,
      );
    } catch (_) {
      // Mismo criterio que la web: si falla el detalle completo (ej. la
      // rúbrica no existe todavía), no rompemos la pantalla — se muestra
      // igual con los datos que ya trae el listado.
      return DetalleEvaluacionCompleto.vacio();
    }
  }
}