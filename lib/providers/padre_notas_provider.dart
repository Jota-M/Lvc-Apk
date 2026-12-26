import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/periodo_evaluacion.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';
import '../services/padre_notas_service.dart';

/// Trimestres del período académico del hijo. Familia por
/// periodo_academico_id porque dos hijos pueden estar en períodos
/// distintos (ej. uno repitió año).
final periodosEvaluacionHijoProvider =
    FutureProvider.autoDispose.family<List<PeriodoEvaluacion>, int>(
  (ref, periodoAcademicoId) async {
    return PadreNotasService.periodosEvaluacion(periodoAcademicoId);
  },
);

/// Trimestre elegido en la pantalla de Notas, uno por hijo (la key es
/// el estudianteId) — así si el padre entra y sale de la pantalla de
/// dos hijos distintos, cada uno recuerda su propio trimestre.
final periodoSeleccionadoHijoProvider =
    StateProvider.family<int?, int>((ref, estudianteId) => null);

/// Libreta Escolar Electrónica oficial (Inicial, Primaria o Secundaria)
/// de una matrícula puntual.
final libretaHijoProvider =
    FutureProvider.autoDispose.family<LibretaEscolarData, int>(
  (ref, matriculaId) async {
    return PadreNotasService.libreta(matriculaId);
  },
);

/// Boletín de un hijo en un trimestre puntual (Primaria/Secundaria).
final boletinHijoProvider = FutureProvider.autoDispose
    .family<List<BoletinItem>, (int matriculaId, int periodoEvaluacionId)>(
  (ref, params) async {
    final (matriculaId, periodoEvaluacionId) = params;
    return PadreNotasService.boletin(matriculaId, periodoEvaluacionId);
  },
);

/// Calificaciones individuales por evaluación del trimestre.
final calificacionesDetalleHijoProvider = FutureProvider.autoDispose.family<
    List<CalificacionEvaluacionPadre>,
    (int matriculaId, int periodoEvaluacionId)>(
  (ref, params) async {
    final (matriculaId, periodoEvaluacionId) = params;
    return PadreNotasService.calificacionesDetalle(
      matriculaId,
      periodoEvaluacionId,
    );
  },
);

/// Informe cualitativo + lista de cotejo de Educación Inicial del trimestre.
/// Usa fallback individual para que un fallo en un endpoint no rompa el otro.
final inicialDetalleHijoProvider = FutureProvider.autoDispose.family<
    ({
      InformeCualitativoInicial? informe,
      List<CotejoInicialItem> cotejos,
    }),
    (int matriculaId, int periodoId)>(
  (ref, params) async {
    final (matriculaId, periodoId) = params;
    final results = await Future.wait<Object?>([
      PadreNotasService.informeInicial(matriculaId, periodoId)
          .catchError((_) => null),
      PadreNotasService.cotejoInicial(matriculaId, periodoId)
          .catchError((_) => <CotejoInicialItem>[]),
    ]);
    return (
      informe: results[0] as InformeCualitativoInicial?,
      cotejos: (results[1] as List<CotejoInicialItem>?) ?? const [],
    );
  },
);
