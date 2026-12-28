import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';
import '../models/notas_docente.dart';
import '../models/padre_tareas.dart';
import '../models/periodo_evaluacion.dart';
import '../services/padre_notas_service.dart';
import '../services/padre_tareas_service.dart';

String _claveMateriaPadre(String? codigo, String? nombre) {
  final c = (codigo ?? '').trim().toLowerCase();
  if (c.isNotEmpty) return c;
  return (nombre ?? '').trim().toLowerCase();
}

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

/// Calificaciones individuales por evaluación del trimestre. Combina el
/// endpoint de calificaciones con `PadreTareasService.tareas` para incluir
/// también prácticas/evaluaciones en curso o recién calificadas sin duplicados.
final calificacionesDetalleHijoProvider = FutureProvider.autoDispose.family<
    List<CalificacionEvaluacionPadre>,
    (int matriculaId, int periodoEvaluacionId)>(
  (ref, params) async {
    final (matriculaId, periodoEvaluacionId) = params;
    final results = await Future.wait<Object>([
      PadreNotasService.calificacionesDetalle(
        matriculaId,
        periodoEvaluacionId,
      ).catchError((_) => <CalificacionEvaluacionPadre>[]),
      PadreTareasService.tareas(
        matriculaId: matriculaId,
        periodoEvaluacionId: periodoEvaluacionId,
      ).catchError(
        (_) => TareasHijoResponse(
          tareas: const [],
          resumen: ResumenTareas.vacio(),
        ),
      ),
    ]);

    final califs = results[0] as List<CalificacionEvaluacionPadre>;
    final tareasResp = results[1] as TareasHijoResponse;

    final lista = <CalificacionEvaluacionPadre>[];
    final idsAgregados = <int>{};

    for (final c in califs) {
      if (!idsAgregados.add(c.evaluacionId)) continue;
      lista.add(c);
    }

    for (final t in tareasResp.tareas) {
      if (!idsAgregados.add(t.evaluacionId)) continue;
      lista.add(
        CalificacionEvaluacionPadre(
          evaluacionId: t.evaluacionId,
          matriculaId: matriculaId,
          puntajeObtenido: t.puntajeObtenido,
          puntajeMaximo: t.puntajeMaximo,
          estaAusente: t.estaAusente ?? false,
          observacion: t.observacionDocente,
          evaluacionNombre: t.evaluacionNombre,
          evaluacionTipo: t.tipo,
          evaluacionFecha: t.fechaEvaluacion ?? t.fechaLimite,
          dimensionNombre: t.dimensionNombre,
          dimensionCodigo: t.dimensionCodigo?.valor,
          materiaCodigo: t.materiaCodigo,
          materiaNombre: t.materiaNombre,
          visibleParaPadres: true,
        ),
      );
    }

    return lista;
  },
);

/// Boletín enriquecido para la vista "Ver en detalle" del padre:
/// completa dimensiones parciales o materias en curso usando
/// `calificacionesDetalleHijoProvider` cuando el trimestre aún no cerró.
final boletinDetalleHijoProvider = FutureProvider.autoDispose
    .family<List<BoletinItem>, (int matriculaId, int periodoEvaluacionId)>(
  (ref, params) async {
    final (matriculaId, periodoEvaluacionId) = params;
    final results = await Future.wait<Object>([
      PadreNotasService.boletin(matriculaId, periodoEvaluacionId)
          .catchError((_) => <BoletinItem>[]),
      ref.watch(
        calificacionesDetalleHijoProvider((matriculaId, periodoEvaluacionId))
            .future,
      ),
    ]);

    final boletin = results[0] as List<BoletinItem>;
    final evals = results[1] as List<CalificacionEvaluacionPadre>;

    final porMateria = <String, List<CalificacionEvaluacionPadre>>{};
    final metaMateria = <String, ({String codigo, String nombre})>{};
    for (final ev in evals) {
      final key = _claveMateriaPadre(ev.materiaCodigo, ev.materiaNombre);
      if (key.isEmpty) continue;
      porMateria.putIfAbsent(key, () => []).add(ev);
      metaMateria.putIfAbsent(
        key,
        () => (
          codigo: ev.materiaCodigo ?? '',
          nombre: ev.materiaNombre ?? ev.materiaCodigo ?? 'Materia',
        ),
      );
    }

    double? promedioDimension(
      List<CalificacionEvaluacionPadre> items,
      String dimCodigo,
    ) {
      final filtradas = items
          .where(
            (e) =>
                (e.dimensionCodigo ?? '').trim().toUpperCase() == dimCodigo &&
                e.puntajeObtenido != null &&
                e.puntajeMaximo > 0,
          )
          .toList();
      if (filtradas.isEmpty) return null;
      final suma = filtradas
          .map((e) => (e.puntajeObtenido! / e.puntajeMaximo) * 100.0)
          .reduce((a, b) => a + b);
      return suma / filtradas.length;
    }

    final vistos = <String>{};
    final enriquecidos = <BoletinItem>[];

    for (final item in boletin) {
      final kCod = _claveMateriaPadre(item.materiaCodigo, null);
      final kNom = _claveMateriaPadre(null, item.materiaNombre);
      if (kCod.isNotEmpty) vistos.add(kCod);
      if (kNom.isNotEmpty) vistos.add(kNom);

      final evalsMat = porMateria[kCod] ?? porMateria[kNom];
      if (evalsMat == null || evalsMat.isEmpty) {
        enriquecidos.add(item);
        continue;
      }

      enriquecidos.add(
        BoletinItem(
          materiaNombre: item.materiaNombre,
          materiaCodigo: item.materiaCodigo,
          notaSer: item.notaSer ?? promedioDimension(evalsMat, 'SER'),
          notaSaber: item.notaSaber ?? promedioDimension(evalsMat, 'SAB'),
          notaHacer: item.notaHacer ?? promedioDimension(evalsMat, 'HAC'),
          notaAuto: item.notaAuto ?? promedioDimension(evalsMat, 'AUT'),
          notaFinal: item.notaFinal,
          notaMinima: item.notaMinima,
          aprobado: item.aprobado,
          estadoPeriodo: item.estadoPeriodo,
        ),
      );
    }

    for (final entry in porMateria.entries) {
      final key = entry.key;
      final meta = metaMateria[key]!;
      final kCod = _claveMateriaPadre(meta.codigo, null);
      final kNom = _claveMateriaPadre(null, meta.nombre);
      if (vistos.contains(key) ||
          (kCod.isNotEmpty && vistos.contains(kCod)) ||
          (kNom.isNotEmpty && vistos.contains(kNom))) {
        continue;
      }
      final evalsMat = entry.value;
      if (evalsMat.isEmpty) continue;

      enriquecidos.add(
        BoletinItem(
          materiaNombre: meta.nombre,
          materiaCodigo: meta.codigo,
          notaSer: promedioDimension(evalsMat, 'SER'),
          notaSaber: promedioDimension(evalsMat, 'SAB'),
          notaHacer: promedioDimension(evalsMat, 'HAC'),
          notaAuto: promedioDimension(evalsMat, 'AUT'),
          notaFinal: null,
          notaMinima: 51,
          aprobado: false,
          estadoPeriodo: 'en_curso',
        ),
      );
    }

    return enriquecidos;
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
