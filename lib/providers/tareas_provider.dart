import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/tarea.dart';
import '../services/estudiante_service.dart';

/// Trae todas las tareas (sin filtro de estado) — el filtrado por
/// pestaña se hace en cliente para no disparar un request por cada tab.
final tareasProvider = FutureProvider.autoDispose<TareasResponse>((ref) async {
  return EstudianteService.tareas();
});