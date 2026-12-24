// providers/asistencia_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/asistencia_docente.dart';
import '../services/asistencia_docente_service.dart';
import '../utils/date_utils.dart';

String _hoy() => DateUtilsBolivia.hoyIso();

/// Fecha seleccionada en la pantalla "Mis materias del día".
/// Compartida entre la lista y el detalle vía query param, igual que en la web.
final fechaAsistenciaProvider = StateProvider<String>((ref) => _hoy());

/// GET /asistencia/mis-asignaciones para una fecha dada.
final misAsignacionesProvider =
    FutureProvider.autoDispose.family<List<AsignacionDocente>, String>((ref, fecha) async {
  return AsistenciaDocenteService.misAsignaciones(fecha: fecha);
});

/// ── Pase de lista ───────────────────────────────────────────────────────
/// Estado local mientras el docente marca la lista, antes de guardar.
/// No usamos FutureProvider acá porque el usuario edita el estado en
/// pantalla (marcaciones) antes de que exista un solo request que lo refleje.
class ListaDiaState {
  final bool isLoading;
  final bool isSaving;
  final List<EstudianteDia> lista;
  final Map<int, RegistroMasivoItem> marcaciones; // key: matricula_id
  final String? error;

  ListaDiaState({
    this.isLoading = false,
    this.isSaving = false,
    this.lista = const [],
    this.marcaciones = const {},
    this.error,
  });

  int get marcados => marcaciones.length;
  int get porcentajeCompletado =>
      lista.isEmpty ? 0 : ((marcados / lista.length) * 100).round();

  ListaDiaState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<EstudianteDia>? lista,
    Map<int, RegistroMasivoItem>? marcaciones,
    String? error,
  }) {
    return ListaDiaState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      lista: lista ?? this.lista,
      marcaciones: marcaciones ?? this.marcaciones,
      error: error,
    );
  }
}

class ListaDiaNotifier extends StateNotifier<ListaDiaState> {
  ListaDiaNotifier() : super(ListaDiaState());

  Future<void> cargar(int asignacionId, String fecha) async {
    state = ListaDiaState(isLoading: true);
    try {
      final res = await AsistenciaDocenteService.listaDia(
        asignacionDocenteId: asignacionId,
        fecha: fecha,
      );
      // Pre-cargamos las marcaciones que ya existían (docente vuelve a la
      // pantalla) para no perder el trabajo ya guardado.
      final marcaciones = <int, RegistroMasivoItem>{};
      for (final est in res.lista) {
        if (est.estado != null) {
          marcaciones[est.matriculaId] = RegistroMasivoItem(
            matriculaId: est.matriculaId,
            estado: est.estado!,
            observaciones: est.observaciones,
          );
        }
      }
      state = ListaDiaState(lista: res.lista, marcaciones: marcaciones);
    } catch (e) {
      state = ListaDiaState(error: 'No se pudo cargar la lista: $e');
    }
  }

  void marcar(int matriculaId, {EstadoAsistencia? estado, String? observaciones}) {
    final actuales = Map<int, RegistroMasivoItem>.from(state.marcaciones);
    if (estado == null) {
      actuales.remove(matriculaId);
    } else {
      final previo = actuales[matriculaId];
      actuales[matriculaId] = RegistroMasivoItem(
        matriculaId: matriculaId,
        estado: estado,
        observaciones: observaciones ?? previo?.observaciones,
      );
    }
    state = state.copyWith(marcaciones: actuales);
  }

  void marcarTodos(EstadoAsistencia estado) {
    final actuales = <int, RegistroMasivoItem>{};
    for (final est in state.lista) {
      actuales[est.matriculaId] = RegistroMasivoItem(matriculaId: est.matriculaId, estado: estado);
    }
    state = state.copyWith(marcaciones: actuales);
  }

  Future<bool> guardar(int asignacionId, String fecha) async {
    state = state.copyWith(isSaving: true);
    try {
      await AsistenciaDocenteService.registrarMasivo(
        asignacionDocenteId: asignacionId,
        fecha: fecha,
        registros: state.marcaciones.values.toList(),
      );
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'No se pudo guardar: $e');
      return false;
    }
  }
}

final listaDiaProvider =
    StateNotifierProvider.autoDispose<ListaDiaNotifier, ListaDiaState>((ref) {
  return ListaDiaNotifier();
});

/// ── Resumen de clase ────────────────────────────────────────────────────
/// family + un "tick" para poder forzar recarga después de guardar el pase
/// de lista, sin acoplar el provider a un StateNotifier innecesario.
final reporteClaseProvider =
    FutureProvider.autoDispose.family<ReporteClase, int>((ref, asignacionId) async {
  return AsistenciaDocenteService.reporteClase(asignacionId);
});

/// ── Permisos pendientes de una asignación ───────────────────────────────
final permisosPendientesProvider =
    FutureProvider.autoDispose.family<List<SolicitudPermiso>, int>((ref, asignacionId) async {
  return AsistenciaDocenteService.permisos(
    asignacionDocenteId: asignacionId,
    estado: 'pendiente',
  );
});
