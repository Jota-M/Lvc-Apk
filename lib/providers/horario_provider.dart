import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/horario.dart';
import '../services/estudiante_service.dart';

/// Horario semanal del estudiante. Valor null significa que el horario
/// del paralelo todavía no fue publicado (no es un error).
final horarioProvider = FutureProvider.autoDispose<HorarioEstudiante?>((ref) async {
  return EstudianteService.horario();
});