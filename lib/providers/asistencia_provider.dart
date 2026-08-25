import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/asistencia.dart';
import '../services/estudiante_service.dart';

/// Resumen porcentual de asistencia por materia (vista principal).
final asistenciaResumenProvider = FutureProvider.autoDispose<List<ReporteAsistenciaMateria>>((ref) async {
  return EstudianteService.asistenciaResumen();
});

/// Historial diario completo (para la pestaña de detalle).
final asistenciaDetalleProvider = FutureProvider.autoDispose<List<AsistenciaDetalleItem>>((ref) async {
  return EstudianteService.asistenciaDetalle();
});