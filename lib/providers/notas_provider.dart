import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/boletin_item.dart';
import '../models/libreta_escolar.dart';
import '../models/materia_resumen.dart';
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

/// Evaluaciones individuales del estudiante en un trimestre, adaptadas al
/// formato usado por `BoletinDetallePadreView`.
final calificacionesDetalleEstudianteProvider = FutureProvider.autoDispose
    .family<List<CalificacionEvaluacionPadre>, int>(
  (ref, periodoEvaluacionId) async {
    final resp = await EstudianteService.tareas(
      periodoEvaluacionId: periodoEvaluacionId,
    );
    return resp.tareas
        .map(
          (TareaEstudiante t) => CalificacionEvaluacionPadre(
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
        )
        .toList();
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
