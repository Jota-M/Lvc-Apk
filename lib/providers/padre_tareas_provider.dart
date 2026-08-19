import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/padre_tareas.dart';
import '../services/padre_tareas_service.dart';

/// Tareas de un hijo en un trimestre puntual — misma key (matriculaId,
/// periodoEvaluacionId) que usa boletinHijoProvider en padre_notas_provider.dart,
/// el trimestre elegido se reusa del mismo periodoSeleccionadoHijoProvider.
final tareasHijoProvider =
FutureProvider.family<TareasHijoResponse, (int matriculaId, int periodoEvaluacionId)>((ref, params) async {
  final (matriculaId, periodoEvaluacionId) = params;
  return PadreTareasService.tareas(matriculaId: matriculaId, periodoEvaluacionId: periodoEvaluacionId);
});

/// Filtros aplicados en cliente (estado / materia / búsqueda), uno por
/// estudianteId — mismo criterio que FiltrosTareas + useTareasHijo en la web.
class FiltrosTareas {
  final EstadoTarea? estado;
  final String? materia;
  final String busqueda;

  const FiltrosTareas({this.estado, this.materia, this.busqueda = ''});

  bool get hayFiltros => estado != null || materia != null || busqueda.trim().isNotEmpty;

  FiltrosTareas copyWith({
    EstadoTarea? estado,
    bool limpiarEstado = false,
    String? materia,
    bool limpiarMateria = false,
    String? busqueda,
  }) {
    return FiltrosTareas(
      estado: limpiarEstado ? null : (estado ?? this.estado),
      materia: limpiarMateria ? null : (materia ?? this.materia),
      busqueda: busqueda ?? this.busqueda,
    );
  }

  static const vacio = FiltrosTareas();
}

final filtrosTareasHijoProvider =
StateProvider.family<FiltrosTareas, int>((ref, estudianteId) => FiltrosTareas.vacio);

/// Detalle completo (adjuntos + rúbrica) de una evaluación puntual.
final detalleEvaluacionProvider =
FutureProvider.family<DetalleEvaluacionCompleto, int>((ref, evaluacionId) async {
  return PadreTareasService.detalleEvaluacion(evaluacionId);
});