// providers/notas_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/notas_docente.dart';
import '../services/notas_docente_service.dart';
import '../services/asistencia_docente_service.dart';
import '../utils/date_utils.dart';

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

/// GET /notas/calificaciones/evaluacion/:evaluacion_id
final calificacionesEvaluacionProvider =
FutureProvider.autoDispose.family<List<CalificacionEstudiante>, int>((ref, evaluacionId) async {
  return NotasDocenteService.calificacionesPorEvaluacion(evaluacionId);
});

/// GET /notas/evaluaciones/:evaluacion_id/entregas — entregas de plataforma enviadas por alumnos
final entregasEvaluacionProvider =
FutureProvider.autoDispose.family<List<EstudianteEntregaItem>, int>((ref, evaluacionId) async {
  return NotasDocenteService.obtenerEntregasDocente(evaluacionId);
});

/// GET /notas/curso/:paralelo_id — consolidado de notas por estudiante y trimestre
final notasCursoProvider =
FutureProvider.autoDispose.family<Map<String, dynamic>, int>((ref, paraleloId) async {
  return NotasDocenteService.notasCurso(paraleloId);
});

class NotasGeneralesParam {
  final int paraleloId;
  final int materiaId;
  final int gradoMateriaId;
  final int asignacionId;
  final List<MateriaDocenteNotas> trimestres;

  const NotasGeneralesParam({
    required this.paraleloId,
    required this.materiaId,
    required this.gradoMateriaId,
    required this.asignacionId,
    required this.trimestres,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NotasGeneralesParam) return false;
    if (paraleloId != other.paraleloId ||
        materiaId != other.materiaId ||
        gradoMateriaId != other.gradoMateriaId ||
        asignacionId != other.asignacionId ||
        trimestres.length != other.trimestres.length) {
      return false;
    }
    for (var i = 0; i < trimestres.length; i++) {
      if (trimestres[i].asignacionId != other.trimestres[i].asignacionId ||
          trimestres[i].periodoEvaluacionId !=
              other.trimestres[i].periodoEvaluacionId) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    paraleloId,
    materiaId,
    gradoMateriaId,
    asignacionId,
    Object.hashAll(
      trimestres.map(
        (t) => Object.hash(t.asignacionId, t.periodoEvaluacionId),
      ),
    ),
  );
}

/// Proveedor robusto y resiliente para la pestaña General (3 Trimestres).
/// Intenta primero el centralizador del backend. Si el endpoint no está desplegado (404),
/// calcula el consolidado de los 3 trimestres usando las evaluaciones y dimensiones
/// bolivianas del docente (SER 10%, SABER 40%, HACER 45%, AUTO 5%), o la nómina del curso.
final notasGeneralesDocenteProvider = FutureProvider.autoDispose
    .family<List<EstudianteConsolidadoNota>, NotasGeneralesParam>((ref, p) async {
  // 1. Intentar obtener centralizador del backend si el endpoint existe en producción
  try {
    final response = await NotasDocenteService.notasCurso(p.paraleloId);
    final estudiantesRaw = (response['estudiantes'] as List?) ?? [];
    if (estudiantesRaw.isNotEmpty) {
      final listaEstudiantesNotas = <EstudianteConsolidadoNota>[];
      for (final est in estudiantesRaw) {
        final materiasAnuales = (est['materias_anuales'] as List?) ?? [];
        final matMatch = materiasAnuales.firstWhere(
          (m) =>
              m['grado_materia_id'] == p.gradoMateriaId ||
              m['materia_id'] == p.materiaId,
          orElse: () => null,
        );

        double? t1;
        double? t2;
        double? t3;
        double? promedio;
        bool? aprobado;

        if (matMatch != null) {
          final trimestres = (matMatch['trimestres'] as List?) ?? [];
          if (trimestres.isNotEmpty && trimestres[0]['nota_final'] != null) {
            t1 = double.tryParse(trimestres[0]['nota_final'].toString());
          }
          if (trimestres.length > 1 && trimestres[1]['nota_final'] != null) {
            t2 = double.tryParse(trimestres[1]['nota_final'].toString());
          }
          if (trimestres.length > 2 && trimestres[2]['nota_final'] != null) {
            t3 = double.tryParse(trimestres[2]['nota_final'].toString());
          }
          if (matMatch['promedio_anual'] != null) {
            promedio = double.tryParse(matMatch['promedio_anual'].toString());
          }
          aprobado = matMatch['aprobado_anual'];
        }

        final nom = est['nombre_completo'] ??
            '${est['apellido_paterno'] ?? ''} ${est['nombres'] ?? ''}'.trim();

        listaEstudiantesNotas.add(
          EstudianteConsolidadoNota(
            matriculaId: est['matricula_id'] ?? 0,
            codigo: est['codigo'] ?? '',
            nombreCompleto: nom.isNotEmpty ? nom : 'Estudiante #${est['matricula_id'] ?? ''}',
            t1: t1,
            t2: t2,
            t3: t3,
            promedioFinal: promedio,
            aprobado: aprobado,
          ),
        );
      }
      if (listaEstudiantesNotas.isNotEmpty) {
        listaEstudiantesNotas.sort((a, b) => a.nombreCompleto.compareTo(b.nombreCompleto));
        return listaEstudiantesNotas;
      }
    }
  } catch (_) {
    // Si retorna 404 u error, continúa al cálculo fallback
  }

  // 2. FALLBACK: Cargar evaluaciones y calcular las notas ponderadas
  return _calcularConsolidadoFallback(p);
});

Future<List<EstudianteConsolidadoNota>> _calcularConsolidadoFallback(NotasGeneralesParam p) async {
  final estudiantesMap = <int, EstudianteConsolidadoNota>{};
  final notasPorTrimestre = <int, Map<int, double>>{0: {}, 1: {}, 2: {}};

  // Ordenar los trimestres disponibles
  final listaTrimestres = List<MateriaDocenteNotas>.from(p.trimestres)
    ..sort((a, b) => (a.periodoEvaluacionId ?? 0).compareTo(b.periodoEvaluacionId ?? 0));

  for (int tIdx = 0; tIdx < listaTrimestres.length && tIdx < 3; tIdx++) {
    final trim = listaTrimestres[tIdx];

    try {
      final evs = await NotasDocenteService.evaluaciones(
        asignacionDocenteId: trim.asignacionId,
        periodoEvaluacionId: trim.periodoEvaluacionId,
      );

      if (evs.isEmpty) continue;

      // Cargar calificaciones de cada evaluación
      final Map<int, List<CalificacionEstudiante>> califsPorEv = {};
      for (final ev in evs) {
        try {
          final califs = await NotasDocenteService.calificacionesPorEvaluacion(ev.id);
          califsPorEv[ev.id] = califs;
          for (final c in califs) {
            if (!estudiantesMap.containsKey(c.matriculaId)) {
              final nombre = '${c.estudianteApellidos} ${c.estudianteNombres}'.trim();
              estudiantesMap[c.matriculaId] = EstudianteConsolidadoNota(
                matriculaId: c.matriculaId,
                codigo: c.estudianteCodigo,
                nombreCompleto: nombre.isNotEmpty ? nombre : 'Estudiante #${c.matriculaId}',
              );
            }
          }
        } catch (_) {}
      }

      // Calcular nota de cada estudiante para este trimestre según dimensiones bolivianas
      for (final matriculaId in estudiantesMap.keys) {
        double calcDim(CodigoDimension dim, double pctDim) {
          final evsDim = evs.where((e) => e.dimensionCodigo == dim).toList();

          if (evsDim.isEmpty) return 0.0;

          double sumaPonderada = 0;
          double sumaPesos = 0;
          bool tieneNota = false;

          for (final ev in evsDim) {
            final lista = califsPorEv[ev.id];
            CalificacionEstudiante? c;
            if (lista != null) {
              for (final item in lista) {
                if (item.matriculaId == matriculaId) {
                  c = item;
                  break;
                }
              }
            }
            final peso = ev.pesoEnDimension > 0 ? ev.pesoEnDimension : 1.0;
            final max = ev.puntajeMaximo > 0 ? ev.puntajeMaximo : 100.0;

            if (c != null) {
              if (c.estaAusente == true) {
                tieneNota = true;
                sumaPesos += peso;
              } else if (c.puntajeObtenido != null) {
                tieneNota = true;
                final normalizada = (c.puntajeObtenido! / max) * 100.0;
                sumaPonderada += normalizada * peso;
                sumaPesos += peso;
              }
            }
          }

          if (!tieneNota || sumaPesos == 0) return 0.0;
          final base100 = (sumaPonderada / sumaPesos);
          return (base100 * pctDim) / 100.0;
        }

        final ser = calcDim(CodigoDimension.ser, 10);
        final sab = calcDim(CodigoDimension.sab, 40);
        final hac = calcDim(CodigoDimension.hac, 45);
        final aut = calcDim(CodigoDimension.aut, 5);

        final totalTrim = double.parse((ser + sab + hac + aut).toStringAsFixed(1));
        if (totalTrim > 0 || evs.isNotEmpty) {
          notasPorTrimestre[tIdx]![matriculaId] = totalTrim;
        }
      }
    } catch (_) {}
  }

  // Si aún no tenemos estudiantes (ninguna evaluación creada todavía),
  // obtenemos la nómina del curso desde la lista de asistencia
  if (estudiantesMap.isEmpty) {
    try {
      final hoy = DateUtilsBolivia.hoyIso();
      final res = await AsistenciaDocenteService.listaDia(
        asignacionDocenteId: p.asignacionId,
        fecha: hoy,
      );
      for (final est in res.lista) {
        final nombre = '${est.estudianteApellidos} ${est.estudianteNombres}'.trim();
        estudiantesMap[est.matriculaId] = EstudianteConsolidadoNota(
          matriculaId: est.matriculaId,
          codigo: est.estudianteCodigo,
          nombreCompleto: nombre.isNotEmpty ? nombre : 'Estudiante #${est.matriculaId}',
        );
      }
    } catch (_) {}
  }

  // Construir la lista consolidada de notas
  final resultado = <EstudianteConsolidadoNota>[];
  for (final entry in estudiantesMap.entries) {
    final matId = entry.key;
    final base = entry.value;

    final t1 = notasPorTrimestre[0]?[matId];
    final t2 = notasPorTrimestre[1]?[matId];
    final t3 = notasPorTrimestre[2]?[matId];

    final notasExistentes = [t1, t2, t3].whereType<double>().toList();
    final promedio = notasExistentes.isNotEmpty
        ? double.parse((notasExistentes.reduce((a, b) => a + b) / notasExistentes.length).toStringAsFixed(1))
        : null;
    final aprobado = promedio != null ? promedio >= 51 : null;

    resultado.add(
      EstudianteConsolidadoNota(
        matriculaId: matId,
        codigo: base.codigo,
        nombreCompleto: base.nombreCompleto,
        t1: t1,
        t2: t2,
        t3: t3,
        promedioFinal: promedio,
        aprobado: aprobado,
      ),
    );
  }

  resultado.sort((a, b) => a.nombreCompleto.compareTo(b.nombreCompleto));
  return resultado;
}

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