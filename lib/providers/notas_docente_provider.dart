// providers/notas_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/notas_docente.dart';
import '../services/notas_docente_service.dart';

/// GET /notas/mis-materias — todas las materias del docente con resumen.
final misMateriasNotasProvider = FutureProvider.autoDispose<List<MateriaDocenteNotas>>((ref) async {
  return NotasDocenteService.misMaterias();
});

/// GET /notas/dimensiones — catálogo (Ser/Saber/Hacer/Autoevaluación) con sus IDs reales.
/// Se necesita porque crear una evaluación exige dimension_evaluacion_id, no el código.
final dimensionesProvider = FutureProvider.autoDispose<List<DimensionEvaluacion>>((ref) async {
  return NotasDocenteService.dimensiones();
});

/// GET /notas/evaluaciones para una asignación — family por (asignacionId,
/// periodoEvaluacionId). La asignación es la misma los 3 trimestres del año,
/// así que filtrar solo por asignacionId traía evaluaciones de todos los
/// trimestres mezcladas; hace falta el periodo para acotar al que el
/// docente eligió.
typedef EvaluacionesParams = ({int asignacionId, int? periodoEvaluacionId});

final evaluacionesProvider =
FutureProvider.autoDispose.family<List<Evaluacion>, EvaluacionesParams>((ref, params) async {
  return NotasDocenteService.evaluaciones(
    asignacionDocenteId: params.asignacionId,
    periodoEvaluacionId: params.periodoEvaluacionId,
  );
});

/// GET /notas/temario/:grado_materia_id — para el selector de tema
/// (solo se usa en dimensiones SAB/HAC, igual que en la web).
final temarioProvider =
FutureProvider.autoDispose.family<List<TemaTemario>, int>((ref, gradoMateriaId) async {
  return NotasDocenteService.temario(gradoMateriaId: gradoMateriaId);
});

/// ── Calificaciones de una evaluación ────────────────────────────────────
/// Igual que ListaDiaNotifier en asistencia: estado local editable mientras
/// el docente carga notas, antes de guardar todo junto.
class CalificacionesState {
  final bool isLoading;
  final bool isSaving;
  final List<CalificacionEstudiante> lista;
  final Map<int, RegistroCalificacionItem> ediciones; // key: matricula_id
  final String? error;

  CalificacionesState({
    this.isLoading = false,
    this.isSaving = false,
    this.lista = const [],
    this.ediciones = const {},
    this.error,
  });

  int get editados => ediciones.length;

  CalificacionesState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<CalificacionEstudiante>? lista,
    Map<int, RegistroCalificacionItem>? ediciones,
    String? error,
  }) {
    return CalificacionesState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      lista: lista ?? this.lista,
      ediciones: ediciones ?? this.ediciones,
      error: error,
    );
  }
}

class CalificacionesNotifier extends StateNotifier<CalificacionesState> {
  CalificacionesNotifier() : super(CalificacionesState());

  Future<void> cargar(int evaluacionId, double puntajeMaximo) async {
    state = CalificacionesState(isLoading: true);
    try {
      final lista = await NotasDocenteService.calificacionesPorEvaluacion(evaluacionId);
      final ediciones = <int, RegistroCalificacionItem>{};
      for (final c in lista) {
        if (c.puntajeObtenido != null || c.estaAusente) {
          ediciones[c.matriculaId] = RegistroCalificacionItem(
            matriculaId: c.matriculaId,
            puntajeObtenido: c.puntajeObtenido ?? 0,
            estaAusente: c.estaAusente,
            observacion: c.observacion,
          );
        }
      }
      state = CalificacionesState(lista: lista, ediciones: ediciones);
    } catch (e) {
      state = CalificacionesState(error: 'No se pudieron cargar las calificaciones: $e');
    }
  }

  void editarNota(int matriculaId, {double? puntaje, bool? ausente, String? observacion}) {
    final actuales = Map<int, RegistroCalificacionItem>.from(state.ediciones);
    final previo = actuales[matriculaId];
    final esAusente = ausente ?? previo?.estaAusente ?? false;
    actuales[matriculaId] = RegistroCalificacionItem(
      matriculaId: matriculaId,
      puntajeObtenido: esAusente ? 0 : (puntaje ?? previo?.puntajeObtenido ?? 0),
      estaAusente: esAusente,
      observacion: observacion ?? previo?.observacion,
    );
    state = state.copyWith(ediciones: actuales);
  }

  void quitarEdicion(int matriculaId) {
    final actuales = Map<int, RegistroCalificacionItem>.from(state.ediciones);
    actuales.remove(matriculaId);
    state = state.copyWith(ediciones: actuales);
  }

  Future<bool> guardar(int evaluacionId) async {
    if (state.ediciones.isEmpty) return false;
    state = state.copyWith(isSaving: true);
    try {
      await NotasDocenteService.registrarMasivo(
        evaluacionId: evaluacionId,
        registros: state.ediciones.values.toList(),
      );
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'No se pudo guardar: $e');
      return false;
    }
  }
}

final calificacionesProvider =
StateNotifierProvider.autoDispose<CalificacionesNotifier, CalificacionesState>((ref) {
  return CalificacionesNotifier();
});