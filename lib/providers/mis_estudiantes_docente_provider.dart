// lib/providers/mis_estudiantes_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/mis_estudiantes_docente.dart';
import '../services/mis_estudiantes_docente_service.dart';

class MisEstudiantesFiltros {
  final int page;
  final int limit;
  final String search;
  final int? gradoId;
  final int? paraleloId;
  final int? asignacionId;

  const MisEstudiantesFiltros({
    this.page = 1,
    this.limit = 12,
    this.search = '',
    this.gradoId,
    this.paraleloId,
    this.asignacionId,
  });

  String get cursoKey {
    if (gradoId == null || paraleloId == null) return 'todos';
    return '$gradoId-$paraleloId';
  }

  MisEstudiantesFiltros copyWith({
    int? page,
    int? limit,
    String? search,
    int? gradoId,
    int? paraleloId,
    int? asignacionId,
    bool clearCurso = false,
  }) {
    return MisEstudiantesFiltros(
      page: page ?? this.page,
      limit: limit ?? this.limit,
      search: search ?? this.search,
      gradoId: clearCurso ? null : (gradoId ?? this.gradoId),
      paraleloId: clearCurso ? null : (paraleloId ?? this.paraleloId),
      asignacionId: clearCurso ? null : (asignacionId ?? this.asignacionId),
    );
  }
}

class MisEstudiantesFiltrosNotifier extends StateNotifier<MisEstudiantesFiltros> {
  MisEstudiantesFiltrosNotifier() : super(const MisEstudiantesFiltros());

  void setSearch(String search) {
    if (state.search == search) return;
    state = state.copyWith(search: search, page: 1);
  }

  void setCurso(int? gradoId, int? paraleloId) {
    if (gradoId == null || paraleloId == null) {
      state = state.copyWith(clearCurso: true, page: 1);
    } else {
      state = state.copyWith(
        gradoId: gradoId,
        paraleloId: paraleloId,
        page: 1,
      );
    }
  }

  void setPage(int page) {
    state = state.copyWith(page: page);
  }

  void reset() {
    state = const MisEstudiantesFiltros();
  }
}

final misEstudiantesFiltrosProvider =
    StateNotifierProvider.autoDispose<MisEstudiantesFiltrosNotifier, MisEstudiantesFiltros>(
  (ref) => MisEstudiantesFiltrosNotifier(),
);

final misEstudiantesListProvider =
    FutureProvider.autoDispose<MisEstudiantesResponse>((ref) async {
  final filtros = ref.watch(misEstudiantesFiltrosProvider);
  return MisEstudiantesDocenteService.listar(
    page: filtros.page,
    limit: filtros.limit,
    search: filtros.search.isEmpty ? null : filtros.search,
    gradoId: filtros.gradoId,
    paraleloId: filtros.paraleloId,
    asignacionId: filtros.asignacionId,
  );
});

final estudianteDetalleDocenteProvider =
    FutureProvider.autoDispose.family<EstudianteDetalleDocente, int>((ref, id) async {
  return MisEstudiantesDocenteService.obtenerPorId(id);
});
