import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';
import '../services/estudiante_service.dart';

/// Trimestres disponibles (período académico activo del estudiante).
final periodosEvaluacionProvider = FutureProvider.autoDispose<List<PeriodoEvaluacion>>((ref) async {
  return EstudianteService.periodosEvaluacion();
});

/// Trimestre actualmente seleccionado en la pantalla de Notas.
/// Se inicializa en null; la screen lo setea al primer período que llegue.
final periodoSeleccionadoProvider = StateProvider<int?>((ref) => null);

/// Boletín del trimestre seleccionado. Se re-ejecuta automáticamente
/// cuando cambia periodoSeleccionadoProvider.
final boletinProvider = FutureProvider.autoDispose<List<BoletinItem>>((ref) async {
  final periodoId = ref.watch(periodoSeleccionadoProvider);
  if (periodoId == null) return [];
  return EstudianteService.boletin(periodoId);
});