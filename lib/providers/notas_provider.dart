import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';
import '../models/materia_resumen.dart';
import '../models/notas_materia.dart';
import '../models/periodo_evaluacion.dart';
import '../models/tarea.dart';
import '../services/estudiante_service.dart';

/// Trimestres disponibles (período académico activo del estudiante).
final periodosEvaluacionProvider =
    FutureProvider.autoDispose<List<PeriodoEvaluacion>>((ref) async {
  return EstudianteService.periodosEvaluacion();
});

/// Trimestre actualmente seleccionado en la pantalla de Notas.
/// Se inicializa en null; la screen lo setea al primer período que llegue.
final periodoSeleccionadoProvider = StateProvider<int?>((ref) => null);

/// Boletín del trimestre seleccionado. Se re-ejecuta automáticamente
/// cuando cambia periodoSeleccionadoProvider.
final boletinProvider = FutureProvider.autoDispose<List<BoletinItem>>((ref) async {
  final periodoId = ref.watch(periodoSeleccionadoProvider);
  if (periodoId == null) return [];
  return EstudianteService.boletin(periodoId);
});

String _claveMateriaNotas(String? codigo, String? nombre) {
  final c = (codigo ?? '').trim().toLowerCase();
  if (c.isNotEmpty) return c;
  return (nombre ?? '').trim().toLowerCase();
}

/// Consulta `GET /estudianted/notas/:grado_materia_id/:periodo_evaluacion_id`
/// para cada materia del estudiante en el trimestre seleccionado, de modo que
/// se muestren también las prácticas/evaluaciones en curso aunque el trimestre
/// todavía no esté cerrado.
final notasPorMateriaTrimestreProvider = FutureProvider.autoDispose.family<
    Map<String, ({MateriaResumen materia, NotasPorMateria detalle})>, int>(
  (ref, periodoEvaluacionId) async {
    var materias = await EstudianteService.misMaterias(
      periodoEvaluacionId: periodoEvaluacionId,
    ).catchError((_) => <MateriaResumen>[]);
    if (materias.isEmpty) {
      materias = await EstudianteService.misMaterias()
          .catchError((_) => <MateriaResumen>[]);
    }
    if (materias.isEmpty) return const {};

    final detalles = await Future.wait<NotasPorMateria>(
      materias.map(
        (m) => EstudianteService.notasPorMateria(
          m.gradoMateriaId,
          periodoEvaluacionId,
        ).catchError((_) => NotasPorMateria.vacio()),
      ),
    );

    final mapa = <String, ({MateriaResumen materia, NotasPorMateria detalle})>{};
    for (var i = 0; i < materias.length; i++) {
      final m = materias[i];
      final kCod = _claveMateriaNotas(m.materiaCodigo, null);
      final kNom = _claveMateriaNotas(null, m.materiaNombre);
      final entry = (materia: m, detalle: detalles[i]);
      if (kCod.isNotEmpty) mapa[kCod] = entry;
      if (kNom.isNotEmpty) mapa[kNom] = entry;
    }
    return mapa;
  },
);

/// Boletín enriquecido para la vista "Ver en detalle" del estudiante:
/// completa dimensiones parciales o materias en curso usando `notasPorMateria`
/// cuando el boletín oficial aún no tiene nota final cerrada.
final boletinDetalleEstudianteProvider = FutureProvider.autoDispose
    .family<List<BoletinItem>, int>(
  (ref, periodoEvaluacionId) async {
    final results = await Future.wait<Object>([
      EstudianteService.boletin(periodoEvaluacionId)
          .catchError((_) => <BoletinItem>[]),
      ref.watch(notasPorMateriaTrimestreProvider(periodoEvaluacionId).future),
    ]);
    final boletin = results[0] as List<BoletinItem>;
    final porMateria = results[1]
        as Map<String, ({MateriaResumen materia, NotasPorMateria detalle})>;

    double? dimPromedio(NotasPorMateria detalle, String codigo) {
      for (final d in detalle.dimensiones) {
        if (d.dimensionCodigo.trim().toUpperCase() == codigo) {
          return d.notaPromedio;
        }
      }
      return null;
    }

    final vistos = <String>{};
    final enriquecidos = <BoletinItem>[];

    for (final item in boletin) {
      final kCod = _claveMateriaNotas(item.materiaCodigo, null);
      final kNom = _claveMateriaNotas(null, item.materiaNombre);
      final key = kCod.isNotEmpty ? kCod : kNom;
      if (kCod.isNotEmpty) vistos.add(kCod);
      if (kNom.isNotEmpty) vistos.add(kNom);

      final match = porMateria[kCod] ?? porMateria[kNom] ?? porMateria[key];
      if (match == null) {
        enriquecidos.add(item);
        continue;
      }

      final det = match.detalle;
      enriquecidos.add(
        BoletinItem(
          materiaNombre: item.materiaNombre,
          materiaCodigo: item.materiaCodigo,
          notaSer: item.notaSer ?? dimPromedio(det, 'SER'),
          notaSaber: item.notaSaber ?? dimPromedio(det, 'SAB'),
          notaHacer: item.notaHacer ?? dimPromedio(det, 'HAC'),
          notaAuto: item.notaAuto ?? dimPromedio(det, 'AUT'),
          notaFinal: item.notaFinal ?? det.notaFinal?.notaFinal,
          notaMinima: item.notaMinima,
          aprobado: item.aprobado || (det.notaFinal?.aprobado ?? false),
          estadoPeriodo: item.estadoPeriodo,
        ),
      );
    }

    final agregadosIds = <int>{};
    for (final entry in porMateria.values) {
      final m = entry.materia;
      if (!agregadosIds.add(m.gradoMateriaId)) continue;
      final kCod = _claveMateriaNotas(m.materiaCodigo, null);
      final kNom = _claveMateriaNotas(null, m.materiaNombre);
      if ((kCod.isNotEmpty && vistos.contains(kCod)) ||
          (kNom.isNotEmpty && vistos.contains(kNom))) {
        continue;
      }
      final det = entry.detalle;
      final tieneDatos = det.evaluaciones.isNotEmpty ||
          det.dimensiones.any((d) => d.notaPromedio != null) ||
          det.notaFinal?.notaFinal != null;
      if (!tieneDatos) continue;

      enriquecidos.add(
        BoletinItem(
          materiaNombre: m.materiaNombre,
          materiaCodigo: m.materiaCodigo,
          notaSer: dimPromedio(det, 'SER'),
          notaSaber: dimPromedio(det, 'SAB'),
          notaHacer: dimPromedio(det, 'HAC'),
          notaAuto: dimPromedio(det, 'AUT'),
          notaFinal: det.notaFinal?.notaFinal,
          notaMinima: 51,
          aprobado: det.notaFinal?.aprobado ?? false,
          estadoPeriodo: det.notaFinal?.estado ?? 'en_curso',
        ),
      );
    }

    return enriquecidos;
  },
);

/// Evaluaciones individuales del estudiante en un trimestre, adaptadas al
/// formato usado por `BoletinDetallePadreView`. Combina `notasPorMateria`
/// (prácticas/evaluaciones calificadas o en curso por materia) y `tareas`
/// para no omitir ninguna actividad.
final calificacionesDetalleEstudianteProvider = FutureProvider.autoDispose
    .family<List<CalificacionEvaluacionPadre>, int>(
  (ref, periodoEvaluacionId) async {
    final results = await Future.wait<Object>([
      ref.watch(notasPorMateriaTrimestreProvider(periodoEvaluacionId).future),
      EstudianteService.tareas(periodoEvaluacionId: periodoEvaluacionId)
          .catchError(
            (_) => TareasResponse(
              tareas: const [],
              resumen: ResumenTareas.vacio(),
            ),
          ),
    ]);

    final porMateria = results[0]
        as Map<String, ({MateriaResumen materia, NotasPorMateria detalle})>;
    final tareasResp = results[1] as TareasResponse;

    final lista = <CalificacionEvaluacionPadre>[];
    final idsAgregados = <int>{};
    final materiasProcesadas = <int>{};

    for (final entry in porMateria.values) {
      final m = entry.materia;
      if (!materiasProcesadas.add(m.gradoMateriaId)) continue;
      for (final ev in entry.detalle.evaluaciones) {
        if (!idsAgregados.add(ev.id)) continue;
        lista.add(
          CalificacionEvaluacionPadre(
            evaluacionId: ev.id,
            matriculaId: 0,
            puntajeObtenido: ev.puntajeObtenido,
            puntajeMaximo: ev.puntajeMaximo,
            estaAusente: ev.estaAusente,
            observacion: ev.observacion,
            evaluacionNombre: ev.evaluacionNombre,
            evaluacionTipo: ev.tipo,
            evaluacionFecha: ev.fecha ?? ev.fechaLimite,
            dimensionNombre: ev.dimensionNombre,
            dimensionCodigo: ev.dimensionCodigo,
            materiaCodigo: m.materiaCodigo,
            materiaNombre: m.materiaNombre,
            visibleParaPadres: true,
          ),
        );
      }
    }

    for (final TareaEstudiante t in tareasResp.tareas) {
      if (!idsAgregados.add(t.evaluacionId)) continue;
      lista.add(
        CalificacionEvaluacionPadre(
          evaluacionId: t.evaluacionId,
          matriculaId: 0,
          puntajeObtenido: t.puntajeObtenido,
          puntajeMaximo: t.puntajeMaximo,
          estaAusente: t.estaAusente,
          observacion: t.observacionDocente,
          evaluacionNombre: t.evaluacionNombre,
          evaluacionTipo: t.tipo,
          evaluacionFecha: t.fechaEvaluacion ?? t.fechaLimite,
          dimensionNombre: t.dimensionNombre,
          dimensionCodigo: t.dimensionCodigo,
          materiaCodigo: t.materiaCodigo,
          materiaNombre: t.materiaNombre,
          visibleParaPadres: true,
        ),
      );
    }

    return lista;
  },
);

/// Libreta Escolar consolidada del estudiante construida exclusivamente con
/// endpoints `/estudianted/*` (perfil, periodos, boletines por trimestre y
/// materias para agrupar por área de conocimiento).
final libretaEstudianteProvider =
    FutureProvider.autoDispose<LibretaEscolarData>((ref) async {
  final headerResults = await Future.wait<Object>([
    EstudianteService.perfil(),
    EstudianteService.periodosEvaluacion(),
    EstudianteService.misMaterias().catchError((_) => <MateriaResumen>[]),
  ]);

  final perfil = headerResults[0] as dynamic;
  final periodosRaw = headerResults[1] as List<PeriodoEvaluacion>;
  final materiasResumen = headerResults[2] as List<MateriaResumen>;

  final periodosOrdenados = [...periodosRaw]
    ..sort((a, b) => a.orden.compareTo(b.orden));
  final trimestres = periodosOrdenados.take(3).toList();

  final boletinesPorTri = await Future.wait<List<BoletinItem>>(
    trimestres.map(
      (p) => EstudianteService.boletin(p.id)
          .catchError((_) => <BoletinItem>[]),
    ),
  );

  // Mapa de área de conocimiento por clave de materia
  final areaPorClave = <String, String>{};
  for (final m in materiasResumen) {
    final area = m.areaConocimiento?.trim();
    if (area != null && area.isNotEmpty) {
      final kCod = m.materiaCodigo.trim().toLowerCase();
      final kNom = m.materiaNombre.trim().toLowerCase();
      if (kCod.isNotEmpty) areaPorClave[kCod] = area;
      if (kNom.isNotEmpty) areaPorClave[kNom] = area;
    }
  }

  final acumulador = <String, _MateriaTriAcc>{};
  for (var triIdx = 0; triIdx < boletinesPorTri.length; triIdx++) {
    for (final item in boletinesPorTri[triIdx]) {
      final cod = item.materiaCodigo.trim().toLowerCase();
      final nom = item.materiaNombre.trim().toLowerCase();
      final key = cod.isNotEmpty ? cod : nom;
      final acc = acumulador.putIfAbsent(
        key,
        () => _MateriaTriAcc(
          codigo: item.materiaCodigo,
          nombre: item.materiaNombre,
          notaMinima: item.notaMinima,
          area: areaPorClave[cod] ??
              areaPorClave[nom] ??
              'ÁREAS CURRICULARES',
        ),
      );
      if (item.notaFinal != null) {
        if (triIdx == 0) {
          acc.t1 = item.notaFinal!;
          acc.tiene1 = true;
        } else if (triIdx == 1) {
          acc.t2 = item.notaFinal!;
          acc.tiene2 = true;
        } else if (triIdx == 2) {
          acc.t3 = item.notaFinal!;
          acc.tiene3 = true;
        }
      }
    }
  }

  // Agrupar por área / campo
  final gruposMap = <String, List<MateriaLibretaItem>>{};
  var ordenCounter = 0;
  for (final acc in acumulador.values) {
    ordenCounter++;
    final notasPresentes = <double>[
      if (acc.tiene1) acc.t1,
      if (acc.tiene2) acc.t2,
      if (acc.tiene3) acc.t3,
    ];
    final promedio = notasPresentes.isEmpty
        ? 0.0
        : notasPresentes.reduce((a, b) => a + b) / notasPresentes.length;
    final tieneTodos = acc.tiene1 && acc.tiene2 && acc.tiene3;

    final materiaItem = MateriaLibretaItem(
      nombre: acc.nombre,
      codigo: acc.codigo,
      ordenOficial: ordenCounter,
      t1: acc.t1,
      t2: acc.t2,
      t3: acc.t3,
      tiene1: acc.tiene1,
      tiene2: acc.tiene2,
      tiene3: acc.tiene3,
      tieneTodos: tieneTodos,
      notaMinima: acc.notaMinima,
      aprobadoAnual: tieneTodos ? promedio >= acc.notaMinima : null,
      promedioNumeral: promedio,
      promedioLiteral: notasPresentes.isEmpty ? '—' : _notaALiteral(promedio),
    );
    gruposMap.putIfAbsent(acc.area, () => []).add(materiaItem);
  }

  final campos = <CampoLibretaGrupo>[];
  var campoOrden = 0;
  gruposMap.forEach((titulo, items) {
    campoOrden++;
    campos.add(
      CampoLibretaGrupo(
        key: titulo.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
        titulo: titulo,
        orden: campoOrden,
        materias: items,
      ),
    );
  });

  // Calcular resumen usando el último trimestre con al menos una nota
  final ultimoBoletinConNota = boletinesPorTri.lastWhere(
    (b) => b.any((item) => item.notaFinal != null),
    orElse: () => boletinesPorTri.isNotEmpty
        ? boletinesPorTri.first
        : const <BoletinItem>[],
  );
  final conNota =
      ultimoBoletinConNota.where((b) => b.notaFinal != null).toList();
  final promedioActual = conNota.isEmpty
      ? null
      : conNota.map((b) => b.notaFinal!).reduce((a, b) => a + b) /
          conNota.length;
  final trimestresConNota =
      boletinesPorTri.where((b) => b.any((i) => i.notaFinal != null)).length;

  final nivelRaw = (perfil.nivelAcademico as String? ?? '').toLowerCase();
  final nivelTipo = nivelRaw.contains('inicial')
      ? 'inicial'
      : (nivelRaw.contains('primaria') ? 'primaria' : 'secundaria');
  final anioEscolaridad = [perfil.gradoNombre, perfil.paraleloNombre]
      .where((e) => e != null && (e as String).trim().isNotEmpty)
      .map((e) => (e as String).trim())
      .join(' ');

  return LibretaEscolarData(
    nivelTipo: nivelTipo,
    gestion: DateTime.now().year.toString(),
    turno: '',
    codigoRude: (perfil.codigoEstudiante as String?) ?? '',
    nombreCompleto: (perfil.nombreCompleto as String?) ?? '',
    anioEscolaridad: anioEscolaridad,
    camposAgrupados: campos,
    resumen: LibretaResumen(
      trimestresPublicados: trimestres.length,
      totalMaterias: acumulador.length,
      trimestresConNota: trimestresConNota,
      promedioActual: promedioActual,
      aprobadas: ultimoBoletinConNota.where((b) => b.aprobado).length,
      reprobadas: ultimoBoletinConNota
          .where((b) => !b.aprobado && b.notaFinal != null)
          .length,
      sinNota:
          ultimoBoletinConNota.where((b) => b.notaFinal == null).length,
    ),
  );
});

class _MateriaTriAcc {
  _MateriaTriAcc({
    required this.codigo,
    required this.nombre,
    required this.notaMinima,
    required this.area,
  });

  final String codigo;
  final String nombre;
  final double notaMinima;
  final String area;
  double t1 = 0;
  double t2 = 0;
  double t3 = 0;
  bool tiene1 = false;
  bool tiene2 = false;
  bool tiene3 = false;
}

String _notaALiteral(double nota) {
  final n = nota.round().clamp(0, 100);
  const unidades = [
    'CERO',
    'UNO',
    'DOS',
    'TRES',
    'CUATRO',
    'CINCO',
    'SEIS',
    'SIETE',
    'OCHO',
    'NUEVE',
    'DIEZ',
    'ONCE',
    'DOCE',
    'TRECE',
    'CATORCE',
    'QUINCE',
    'DIECISÉIS',
    'DIECISIETE',
    'DIECIOCHO',
    'DIECINUEVE',
    'VEINTE',
  ];
  const decenas = [
    '',
    '',
    'VEINTI',
    'TREINTA',
    'CUARENTA',
    'CINCUENTA',
    'SESENTA',
    'SETENTA',
    'OCHENTA',
    'NOVENTA',
  ];

  if (n == 100) return 'CIEN';
  if (n <= 20) return unidades[n];
  final d = n ~/ 10;
  final u = n % 10;
  if (d == 2) return '${decenas[2]}${unidades[u]}';
  if (u == 0) return decenas[d];
  return '${decenas[d]} Y ${unidades[u]}';
}
