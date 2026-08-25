import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';
import '../services/padre_notas_service.dart';

/// Trimestres del período académico del hijo. Familia por
/// periodo_academico_id porque dos hijos pueden estar en períodos
/// distintos (ej. uno repitió año).
final periodosEvaluacionHijoProvider =
FutureProvider.autoDispose.family<List<PeriodoEvaluacion>, int>((ref, periodoAcademicoId) async {
  return PadreNotasService.periodosEvaluacion(periodoAcademicoId);
});

/// Trimestre elegido en la pantalla de Notas, uno por hijo (la key es
/// el estudianteId) — así si el padre entra y sale de la pantalla de
/// dos hijos distintos, cada uno recuerda su propio trimestre.
final periodoSeleccionadoHijoProvider = StateProvider.family<int?, int>((ref, estudianteId) => null);

/// Boletín de un hijo en un trimestre puntual.
final boletinHijoProvider =
FutureProvider.autoDispose.family<List<BoletinItem>, (int matriculaId, int periodoEvaluacionId)>((ref, params) async {
  final (matriculaId, periodoEvaluacionId) = params;
  return PadreNotasService.boletin(matriculaId, periodoEvaluacionId);
});