import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/materia_resumen.dart';
import '../services/estudiante_service.dart';

/// Todas las materias del estudiante (sin filtro de trimestre —
/// el backend resuelve el trimestre vigente automáticamente cuando
/// no se pasa periodo_evaluacion_id).
final misMateriasProvider = FutureProvider.autoDispose<List<MateriaResumen>>((ref) async {
  return EstudianteService.misMaterias();
});