// screens/dashboard/docente/tareas/docente_materia_tareas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';

import 'configurar_ser_screen.dart';
import 'crear_evaluacion_ia_screen.dart';
import 'docente_tarea_detalle_screen.dart';
import '../widgets/docente_module_ui.dart';
import 'nueva_tarea_screen.dart';
import 'planilla_ser_screen.dart';

enum _FiltroTareas { todas, vigentes, finalizadas }

const List<CodigoDimension> _ordenDimensiones = [
  CodigoDimension.ser,
  CodigoDimension.sab,
  CodigoDimension.hac,
  CodigoDimension.aut,
];

/// Pantalla de entrada para las tareas de una materia.
///
/// Cuando la materia tiene varios trimestres, primero muestra botones para
/// elegir el trimestre (`1er Trimestre`, `2do Trimestre`, etc.) antes de
/// listar las tareas. Si solo hay un trimestre, abre directamente las tareas.
class DocenteMateriaTareasScreen extends StatelessWidget {
  const DocenteMateriaTareasScreen({
    super.key,
    required this.materia,
    required this.trimestres,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;

  @override
  Widget build(BuildContext context) {
    if (trimestres.length <= 1) {
      return DocenteTrimestreTareasScreen(
        materia: trimestres.isNotEmpty ? trimestres.first : materia,
      );
    }

    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: materia.materiaNombre,
                subtitulo:
                    '${materia.gradoNombre} "${materia.paraleloNombre}" · Trimestres',
                trailingIcon: Icons.assignment_rounded,
              ),
              Expanded(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    DocenteSectionHeader(
                      icon: Icons.calendar_month_rounded,
                      titulo: 'Selecciona un trimestre',
                      countLabel: '${trimestres.length}',
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < trimestres.length; i++)
                      _TrimestreButtonCard(
                        key: ValueKey(
                          'trimestre_btn_${trimestres[i].periodoEvaluacionId ?? i}',
                        ),
                        trimestre: trimestres[i],
                        accentText: accentText,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DocenteTrimestreTareasScreen(
                              materia: trimestres[i],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrimestreButtonCard extends StatelessWidget {
  const _TrimestreButtonCard({
    super.key,
    required this.trimestre,
    required this.accentText,
    required this.onTap,
  });

  final MateriaDocenteNotas trimestre;
  final Color accentText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final titulo = trimestre.trimestreNombre ?? trimestre.periodoNombre;
    final mostrarSubtitulo = trimestre.trimestreNombre != null &&
        trimestre.periodoNombre.isNotEmpty &&
        trimestre.periodoNombre != trimestre.trimestreNombre;

    final serColor = Color(dimensionesConfig[CodigoDimension.ser]!.colorHex);
    final sabColor = Color(dimensionesConfig[CodigoDimension.sab]!.colorHex);
    final hacColor = Color(dimensionesConfig[CodigoDimension.hac]!.colorHex);

    return DocenteSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DocenteIconBox(icon: Icons.calendar_today_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: p.titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (mostrarSubtitulo) ...[
                      const SizedBox(height: 2),
                      Text(
                        trimestre.periodoNombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ver tareas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: accentText,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: accentText,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              DocenteBadgePill(
                label:
                    '${trimestre.totalEvaluaciones} ${trimestre.totalEvaluaciones == 1 ? 'evaluación' : 'evaluaciones'}',
                icon: Icons.assignment_outlined,
              ),
              if (trimestre.evaluacionesSer > 0)
                DocenteBadgePill(
                  label: 'Ser: ${trimestre.evaluacionesSer}',
                  color: serColor,
                ),
              if (trimestre.evaluacionesSaber > 0)
                DocenteBadgePill(
                  label: 'Saber: ${trimestre.evaluacionesSaber}',
                  color: sabColor,
                ),
              if (trimestre.evaluacionesHacer > 0)
                DocenteBadgePill(
                  label: 'Hacer: ${trimestre.evaluacionesHacer}',
                  color: hacColor,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Lista de tareas y prácticas de un trimestre específico, agrupadas y
/// ordenadas por dimensión (`Ser`, `Saber`, `Hacer`, `Autoevaluación`).
class DocenteTrimestreTareasScreen extends ConsumerStatefulWidget {
  const DocenteTrimestreTareasScreen({
    super.key,
    required this.materia,
  });

  final MateriaDocenteNotas materia;

  @override
  ConsumerState<DocenteTrimestreTareasScreen> createState() =>
      _DocenteTrimestreTareasScreenState();
}

class _DocenteTrimestreTareasScreenState
    extends ConsumerState<DocenteTrimestreTareasScreen> {
  _FiltroTareas _filtroEstado = _FiltroTareas.todas;
  CodigoDimension? _filtroDimension;

  void _refrescar() {
    ref.invalidate(
      evaluacionesProvider((
        asignacionId: widget.materia.asignacionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId,
      )),
    );
  }

  DateTime? _parseFecha(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }

  bool _esVigente(Evaluacion ev) {
    final limite = _parseFecha(ev.fechaLimite);
    if (limite == null) return true;
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final limiteDia = DateTime(limite.year, limite.month, limite.day);
    return !limiteDia.isBefore(hoy);
  }

  List<Evaluacion> _ordenarTareasEnDimension(List<Evaluacion> lista) {
    final copia = [...lista];
    copia.sort((a, b) {
      final aVig = _esVigente(a);
      final bVig = _esVigente(b);
      if (aVig != bVig) return aVig ? -1 : 1;

      final aLim = _parseFecha(a.fechaLimite);
      final bLim = _parseFecha(b.fechaLimite);
      if (aLim != null && bLim != null) {
        final cmp = aLim.compareTo(bLim);
        if (cmp != 0) return cmp;
      } else if (aLim != null) {
        return -1;
      } else if (bLim != null) {
        return 1;
      }

      return b.id.compareTo(a.id);
    });
    return copia;
  }

  Future<void> _crearTarea({CodigoDimension? dimensionInicial}) async {
    final dim = dimensionInicial ?? _filtroDimension;
    final creada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevaTareaScreen(
          materia: widget.materia,
          dimensionInicial: dim,
          bloquearDimension: dim == CodigoDimension.aut,
        ),
      ),
    );
    if (creada == true) _refrescar();
  }

  Future<void> _abrirIaAutoevaluacion() async {
    final creada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CrearEvaluacionIaScreen(
          materia: widget.materia,
          dimensionInicial: CodigoDimension.aut,
          bloquearDimension: true,
        ),
      ),
    );
    if (creada == true) _refrescar();
  }

  Future<void> _abrirConfigurarSer([
    List<Evaluacion> existentes = const [],
  ]) async {
    final cambio = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ConfigurarSerScreen(
          materia: widget.materia,
          aspectosExistentes: existentes,
        ),
      ),
    );
    if (cambio == true) _refrescar();
  }

  Future<void> _abrirPlanillaSer(List<Evaluacion> serEvs) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlanillaSerScreen(
          materia: widget.materia,
          evaluacionesSer: serEvs,
        ),
      ),
    );
    _refrescar();
  }

  Future<void> _editarTarea(Evaluacion ev) async {
    final bool? modificado;
    if (ev.esVirtual || ev.tipo == TipoEvaluacion.examen) {
      modificado = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CrearEvaluacionIaScreen(
            materia: widget.materia,
            evaluacionExistente: ev,
          ),
        ),
      );
    } else {
      modificado = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => NuevaTareaScreen(
            materia: widget.materia,
            evaluacionExistente: ev,
            bloquearDimension: ev.dimensionCodigo == CodigoDimension.aut,
          ),
        ),
      );
    }
    if (modificado == true) _refrescar();
  }

  Future<void> _confirmarYEliminarTarea(Evaluacion ev) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Eliminar práctica'),
        content: Text(
          '¿Seguro que deseas eliminar "${ev.nombre}"? Se perderán sus calificaciones y entregas asociadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    try {
      await NotasDocenteService.eliminarEvaluacion(ev.id);
      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      ref.invalidate(misMateriasNotasProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Práctica "${ev.nombre}" eliminada'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      _refrescar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar práctica: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final isDark = p.isDark;
    final trimestreLabel =
        widget.materia.trimestreNombre ?? widget.materia.periodoNombre;

    final evaluacionesAsync = ref.watch(
      evaluacionesProvider((
        asignacionId: widget.materia.asignacionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId,
      )),
    );

    return Scaffold(
      backgroundColor: p.bgColor,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: isDark ? const Color(0xFF141414) : Colors.white,
        onPressed: () => _crearTarea(),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text(
          'Nueva Tarea',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.materia.materiaNombre,
                subtitulo:
                    '${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}" · $trimestreLabel',
                trailingIcon: Icons.assignment_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async => _refrescar(),
                  child: evaluacionesAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'Error al cargar tareas.\n$e',
                      onRetry: _refrescar,
                    ),
                    data: (todasEvaluaciones) {
                      // Filtramos evaluaciones que correspondan a tarea o examen virtual
                      final tareas = todasEvaluaciones.where((ev) {
                        final esTipoTarea = ev.tipo == TipoEvaluacion.tarea;
                        final esExamenVirtual = ev.tipo == TipoEvaluacion.examen;
                        final nombreLower = ev.nombre.toLowerCase();
                        final nombreIndicaTarea =
                            nombreLower.contains('tarea') ||
                                nombreLower.contains('práctica') ||
                                nombreLower.contains('practica') ||
                                nombreLower.contains('cuestionario') ||
                                nombreLower.contains('evaluación') ||
                                nombreLower.contains('evaluacion') ||
                                nombreLower.contains('actividad');
                        return esTipoTarea ||
                            esExamenVirtual ||
                            nombreIndicaTarea ||
                            ev.instrucciones != null ||
                            ev.dimensionCodigo == CodigoDimension.ser ||
                            ev.dimensionCodigo == CodigoDimension.aut;
                      }).toList();

                      // Conteo por dimensión
                      final conteoDimension = <CodigoDimension, int>{
                        for (final d in _ordenDimensiones) d: 0,
                      };
                      for (final ev in tareas) {
                        final dim = ev.dimensionCodigo ?? CodigoDimension.hac;
                        conteoDimension[dim] = (conteoDimension[dim] ?? 0) + 1;
                      }

                      // Filtrado por dimensión
                      final tareasEnDimension = _filtroDimension == null
                          ? tareas
                          : tareas
                              .where(
                                (ev) =>
                                    (ev.dimensionCodigo ??
                                        CodigoDimension.hac) ==
                                    _filtroDimension,
                              )
                              .toList();

                      // Conteo por estado dentro de la dimensión activa
                      final vigentes =
                          tareasEnDimension.where(_esVigente).toList();
                      final finalizadas =
                          tareasEnDimension.where((e) => !_esVigente(e)).toList();

                      // Filtrado final por estado
                      final tareasFiltradas = tareasEnDimension.where((ev) {
                        if (_filtroEstado == _FiltroTareas.vigentes) {
                          return _esVigente(ev);
                        }
                        if (_filtroEstado == _FiltroTareas.finalizadas) {
                          return !_esVigente(ev);
                        }
                        return true;
                      }).toList();

                      // Agrupamiento por dimensión en orden canónico
                      final grupos = <CodigoDimension, List<Evaluacion>>{};
                      for (final ev in tareasFiltradas) {
                        final dim = ev.dimensionCodigo ?? CodigoDimension.hac;
                        grupos.putIfAbsent(dim, () => []).add(ev);
                      }
                      final dimsVisibles = _filtroDimension != null
                          ? [_filtroDimension!]
                          : _ordenDimensiones;

                      return Column(
                        children: [
                          // ── Fila 1: Filtros por Dimensión ──
                          SizedBox(
                            height: 46,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                              children: [
                                PadreFilterPill(
                                  key: const ValueKey('filtro_dim_TODAS'),
                                  label: 'Todas (${tareas.length})',
                                  selected: _filtroDimension == null,
                                  onTap: () =>
                                      setState(() => _filtroDimension = null),
                                ),
                                for (final dim in _ordenDimensiones) ...[
                                  const SizedBox(width: 8),
                                  PadreFilterPill(
                                    key: ValueKey('filtro_dim_${dim.valor}'),
                                    label:
                                        '${dimensionesConfig[dim]!.label} (${conteoDimension[dim] ?? 0})',
                                    selected: _filtroDimension == dim,
                                    activeColor:
                                        Color(dimensionesConfig[dim]!.colorHex),
                                    onTap: () =>
                                        setState(() => _filtroDimension = dim),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // ── Fila 2: Filtros por Estado ──
                          SizedBox(
                            height: 44,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                              children: [
                                PadreFilterPill(
                                  label: 'Todas (${tareasEnDimension.length})',
                                  selected: _filtroEstado == _FiltroTareas.todas,
                                  onTap: () => setState(
                                    () => _filtroEstado = _FiltroTareas.todas,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Vigentes (${vigentes.length})',
                                  selected:
                                      _filtroEstado == _FiltroTareas.vigentes,
                                  onTap: () => setState(
                                    () =>
                                        _filtroEstado = _FiltroTareas.vigentes,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Finalizadas (${finalizadas.length})',
                                  selected: _filtroEstado ==
                                      _FiltroTareas.finalizadas,
                                  onTap: () => setState(
                                    () => _filtroEstado =
                                        _FiltroTareas.finalizadas,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // ── Lista agrupada y ordenada por Dimensión ──
                          Expanded(
                            child: tareasFiltradas.isEmpty
                                ? ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: EdgeInsets.all(
                                      (_filtroDimension ==
                                                  CodigoDimension.aut ||
                                              _filtroDimension ==
                                                  CodigoDimension.ser)
                                          ? 16
                                          : 32,
                                    ),
                                    children: _filtroDimension ==
                                            CodigoDimension.aut
                                        ? [
                                            const SizedBox(height: 8),
                                            _CardAutoevaluacionRapida(
                                              materia: widget.materia,
                                              onCreated: _refrescar,
                                              onPersonalizar: () => _crearTarea(
                                                dimensionInicial:
                                                    CodigoDimension.aut,
                                              ),
                                              onConIa: _abrirIaAutoevaluacion,
                                            ),
                                          ]
                                        : _filtroDimension ==
                                                CodigoDimension.ser
                                            ? [
                                                const SizedBox(height: 8),
                                                _CardSerRapida(
                                                  onConfigurar: () =>
                                                      _abrirConfigurarSer(),
                                                ),
                                              ]
                                            : [
                                            const SizedBox(height: 40),
                                            Center(
                                              child: Container(
                                                width: 80,
                                                height: 80,
                                                decoration: BoxDecoration(
                                                  color: p.accent
                                                      .withValues(alpha: 0.12),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(
                                                  Icons.assignment_outlined,
                                                  size: 40,
                                                  color: p.accent,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            Text(
                                              tareas.isEmpty
                                                  ? 'No tienes tareas asignadas en este trimestre'
                                                  : _filtroDimension != null
                                                      ? 'No hay tareas en ${dimensionesConfig[_filtroDimension!]!.label}'
                                                      : 'No hay tareas con el filtro seleccionado',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                                color: p.titleColor,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              tareas.isEmpty ||
                                                      _filtroDimension != null
                                                  ? 'Presiona el botón para publicar una práctica o tarea escolar.'
                                                  : 'Prueba cambiando el filtro de dimensión o estado.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: p.subtitleColor,
                                              ),
                                            ),
                                            if (tareas.isEmpty ||
                                                _filtroDimension != null) ...[
                                              const SizedBox(height: 24),
                                              Center(
                                                child: ElevatedButton.icon(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor: p.accent,
                                                    foregroundColor: isDark
                                                        ? const Color(
                                                            0xFF141414,
                                                          )
                                                        : Colors.white,
                                                    shape:
                                                        RoundedRectangleBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        12,
                                                      ),
                                                    ),
                                                  ),
                                                  onPressed: () => _crearTarea(
                                                    dimensionInicial:
                                                        _filtroDimension,
                                                  ),
                                                  icon: const Icon(
                                                    Icons.add_task_rounded,
                                                  ),
                                                  label: Text(
                                                    _filtroDimension != null
                                                        ? 'Crear tarea en ${dimensionesConfig[_filtroDimension!]!.label}'
                                                        : 'Crear Primera Tarea',
                                                  ),
                                                ),
                                              ),
                                            ],
                                            if (tareas.isEmpty &&
                                                _filtroDimension == null &&
                                                _filtroEstado ==
                                                    _FiltroTareas.todas) ...[
                                              const SizedBox(height: 24),
                                              _CardSerRapida(
                                                onConfigurar: () =>
                                                    _abrirConfigurarSer(),
                                              ),
                                              const SizedBox(height: 12),
                                              _CardAutoevaluacionRapida(
                                                materia: widget.materia,
                                                onCreated: _refrescar,
                                                onPersonalizar: () =>
                                                    _crearTarea(
                                                  dimensionInicial:
                                                      CodigoDimension.aut,
                                                ),
                                                onConIa:
                                                    _abrirIaAutoevaluacion,
                                              ),
                                            ],
                                          ],
                                  )
                                : ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      8,
                                      16,
                                      88,
                                    ),
                                    children: [
                                      if (_filtroDimension == null &&
                                          _filtroEstado ==
                                              _FiltroTareas.todas &&
                                          (conteoDimension[
                                                      CodigoDimension.ser] ??
                                                  0) ==
                                              0) ...[
                                        _DimensionSectionHeader(
                                          dimension: CodigoDimension.ser,
                                          count: 0,
                                          onAdd: () => _abrirConfigurarSer(),
                                        ),
                                        const SizedBox(height: 8),
                                        _CardSerRapida(
                                          onConfigurar: () =>
                                              _abrirConfigurarSer(),
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      for (final dim in dimsVisibles)
                                        if ((grupos[dim] ?? const [])
                                            .isNotEmpty) ...[
                                          _DimensionSectionHeader(
                                            dimension: dim,
                                            count: grupos[dim]!.length,
                                            onAdd: dim == CodigoDimension.ser
                                                ? () => _abrirConfigurarSer(
                                                      grupos[dim]!,
                                                    )
                                                : () => _crearTarea(
                                                      dimensionInicial: dim,
                                                    ),
                                          ),
                                          const SizedBox(height: 8),
                                          if (dim == CodigoDimension.ser) ...[
                                            _BarraPlanillaSer(
                                              onCalificar: () =>
                                                  _abrirPlanillaSer(
                                                _ordenarTareasEnDimension(
                                                  grupos[dim]!,
                                                ),
                                              ),
                                              onAgregarAspecto: () =>
                                                  _abrirConfigurarSer(
                                                grupos[dim]!,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                          ],
                                          for (final ev
                                              in _ordenarTareasEnDimension(
                                            grupos[dim]!,
                                          ))
                                            _TareaDocenteCard(
                                              evaluacion: ev,
                                              materia: widget.materia,
                                              onEdit: () => _editarTarea(ev),
                                              onDelete: () =>
                                                  _confirmarYEliminarTarea(ev),
                                              onTap: () async {
                                                await Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        DocenteTareaDetalleScreen(
                                                      evaluacion: ev,
                                                      materia: widget.materia,
                                                    ),
                                                  ),
                                                );
                                                _refrescar();
                                              },
                                            ),
                                          const SizedBox(height: 14),
                                        ],
                                      if (_filtroDimension == null &&
                                          _filtroEstado ==
                                              _FiltroTareas.todas &&
                                          (conteoDimension[
                                                      CodigoDimension.aut] ??
                                                  0) ==
                                              0) ...[
                                        _DimensionSectionHeader(
                                          dimension: CodigoDimension.aut,
                                          count: 0,
                                          onAdd: () => _crearTarea(
                                            dimensionInicial:
                                                CodigoDimension.aut,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        _CardAutoevaluacionRapida(
                                          materia: widget.materia,
                                          onCreated: _refrescar,
                                          onPersonalizar: () => _crearTarea(
                                            dimensionInicial:
                                                CodigoDimension.aut,
                                          ),
                                          onConIa: _abrirIaAutoevaluacion,
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardSerRapida extends StatelessWidget {
  const _CardSerRapida({required this.onConfigurar});

  final VoidCallback onConfigurar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const serColor = Color(0xFF10B981);

    return DocenteSurfaceCard(
      key: const ValueKey('card_ser_rapida'),
      accentOverride: serColor,
      highlighted: true,
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DocenteIconBox(
                icon: Icons.verified_user_rounded,
                color: serColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Evaluación del SER (10%)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: p.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Define aspectos (Puntualidad, Respeto, Responsabilidad) y califica a todo el curso en una sola planilla.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: serColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
              ),
              onPressed: onConfigurar,
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: const Text(
                'Configurar aspectos del SER',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarraPlanillaSer extends StatelessWidget {
  const _BarraPlanillaSer({
    required this.onCalificar,
    required this.onAgregarAspecto,
  });

  final VoidCallback onCalificar;
  final VoidCallback onAgregarAspecto;

  @override
  Widget build(BuildContext context) {
    const serColor = Color(0xFF10B981);

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            key: const ValueKey('btn_calificar_ser_planilla'),
            style: ElevatedButton.styleFrom(
              backgroundColor: serColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            ),
            onPressed: onCalificar,
            icon: const Icon(Icons.table_chart_rounded, size: 16),
            label: const Text(
              'Calificar SER (Planilla)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: serColor,
            side: const BorderSide(color: serColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          ),
          onPressed: onAgregarAspecto,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: const Text(
            'Aspectos',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CardAutoevaluacionRapida extends ConsumerStatefulWidget {
  const _CardAutoevaluacionRapida({
    required this.materia,
    required this.onCreated,
    required this.onPersonalizar,
    required this.onConIa,
  });

  final MateriaDocenteNotas materia;
  final VoidCallback onCreated;
  final VoidCallback onPersonalizar;
  final VoidCallback onConIa;

  @override
  ConsumerState<_CardAutoevaluacionRapida> createState() =>
      _CardAutoevaluacionRapidaState();
}

class _CardAutoevaluacionRapidaState
    extends ConsumerState<_CardAutoevaluacionRapida> {
  bool _creando = false;

  String _fmtFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _crearRapido() async {
    final periodoId = widget.materia.periodoEvaluacionId;
    if (periodoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay un trimestre activo para esta materia.'),
        ),
      );
      return;
    }

    setState(() => _creando = true);
    try {
      final dimensiones = await ref.read(dimensionesProvider.future);
      final dimObj = dimensiones.firstWhere(
        (d) => d.codigo == CodigoDimension.aut,
        orElse: () => dimensiones.last,
      );
      final hoy = DateTime.now();
      final limite = hoy.add(const Duration(days: 7));
      final trimLabel =
          widget.materia.trimestreNombre ?? widget.materia.periodoNombre;

      await NotasDocenteService.crearEvaluacion(
        asignacionDocenteId: widget.materia.asignacionId,
        dimensionEvaluacionId: dimObj.id,
        periodoEvaluacionId: periodoId,
        nombre: 'Autoevaluación · $trimLabel',
        tipo: TipoEvaluacion.tarea,
        descripcion: 'Autoevaluación del estudiante (5% de la nota trimestral)',
        instrucciones: codificarPreguntasAutoevaluacion(
          preguntasAutoevaluacion,
        ),
        fecha: _fmtFecha(hoy),
        fechaLimite: _fmtFecha(limite),
        puntajeMaximo: 5,
        pesoEnDimension: 1,
        visibleParaPadres: true,
        permiteEntregaArchivo: false,
      );

      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: periodoId,
        )),
      );
      ref.invalidate(misMateriasNotasProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Autoevaluación habilitada para los estudiantes!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      widget.onCreated();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al habilitar autoevaluación: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _creando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const colAuto = Color(0xFF8B5CF6);

    return DocenteSurfaceCard(
      key: const ValueKey('card_autoevaluacion_rapida'),
      accentOverride: colAuto,
      highlighted: true,
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const DocenteIconBox(
                icon: Icons.psychology_outlined,
                color: colAuto,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Autoevaluación del Trimestre (5%)',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: p.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Los estudiantes se califican del 1 al 5 y responden sus reflexiones desde la app.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: colAuto,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
                padding:
                    const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
              ),
              onPressed: _creando ? null : _crearRapido,
              icon: _creando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.flash_on_rounded, size: 17),
              label: const Text(
                'Habilitar Autoevaluación (1 toque)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colAuto,
                    side: const BorderSide(color: colAuto),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 8,
                    ),
                  ),
                  onPressed: widget.onPersonalizar,
                  icon: const Icon(Icons.edit_note_rounded, size: 17),
                  label: const Text(
                    'Editar preguntas',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colAuto,
                    side: const BorderSide(color: colAuto),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                      horizontal: 8,
                    ),
                  ),
                  onPressed: widget.onConIa,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text(
                    'Con IA',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DimensionSectionHeader extends StatelessWidget {
  const _DimensionSectionHeader({
    required this.dimension,
    required this.count,
    required this.onAdd,
  });

  final CodigoDimension dimension;
  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final cfg = dimensionesConfig[dimension]!;
    final color = Color(cfg.colorHex);

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '${cfg.label} (${cfg.porcentaje}%)',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        const Spacer(),
        Material(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onAdd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add_rounded, size: 14, color: color),
                  const SizedBox(width: 3),
                  Text(
                    'Nueva',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TareaDocenteCard extends StatelessWidget {
  const _TareaDocenteCard({
    required this.evaluacion,
    required this.materia,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final Evaluacion evaluacion;
  final MateriaDocenteNotas materia;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final dim = evaluacion.dimensionCodigo ?? CodigoDimension.hac;
    final dimCfg = dimensionesConfig[dim]!;
    final dimColor = Color(dimCfg.colorHex);

    String plazoTexto = 'Sin fecha límite';
    Color plazoColor = Colors.grey;
    if (evaluacion.fechaLimite != null) {
      try {
        final limite = DateTime.parse(evaluacion.fechaLimite!);
        final ahora = DateTime.now();
        final hoy = DateTime(ahora.year, ahora.month, ahora.day);
        final limiteDia = DateTime(limite.year, limite.month, limite.day);
        final diffDias = limiteDia.difference(hoy).inDays;
        if (diffDias < 0) {
          plazoTexto = 'Vencida';
          plazoColor = const Color(0xFFDC2626);
        } else if (diffDias == 0) {
          plazoTexto = 'Vence hoy';
          plazoColor = const Color(0xFFF59E0B);
        } else if (diffDias == 1) {
          plazoTexto = 'Vence mañana';
          plazoColor = const Color(0xFF2563EB);
        } else {
          plazoTexto = 'Vence en $diffDias d';
          plazoColor = const Color(0xFF16A34A);
        }
      } catch (_) {
        plazoTexto = evaluacion.fechaLimite!;
      }
    }

    return DocenteSurfaceCard(
      onTap: onTap,
      accentOverride: dimColor,
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MiniBadge(
                      label: dimCfg.label,
                      color: dimColor,
                    ),
                    _MiniBadge(
                      label: plazoTexto,
                      color: plazoColor,
                      icon: Icons.timer_outlined,
                    ),
                    if (evaluacion.tipo == TipoEvaluacion.examen)
                      const _MiniBadge(
                        label: 'Virtual IA',
                        color: Color(0xFF7C3AED),
                        icon: Icons.auto_awesome_rounded,
                      ),
                    _MiniBadge(
                      label: evaluacion.visibleParaPadres ? 'Visible' : 'Oculto',
                      color: evaluacion.visibleParaPadres
                          ? const Color(0xFF16A34A)
                          : Colors.grey,
                      icon: evaluacion.visibleParaPadres
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                    ),
                    if (evaluacion.permiteEntregaArchivo)
                      const _MiniBadge(
                        label: 'Entrega digital',
                        color: Color(0xFF0288D1),
                        icon: Icons.cloud_upload_rounded,
                        outlined: true,
                      ),
                    if (evaluacion.fotoUrl != null)
                      const Icon(
                        Icons.attach_file_rounded,
                        size: 16,
                        color: Colors.grey,
                      ),
                  ],
                ),
              ),
              if (onEdit != null || onDelete != null)
                PopupMenuButton<String>(
                  key: ValueKey('tarea_menu_${evaluacion.id}'),
                  padding: EdgeInsets.zero,
                  iconSize: 20,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: p.subtitleColor,
                  ),
                  tooltip: 'Opciones',
                  onSelected: (value) {
                    if (value == 'editar') onEdit?.call();
                    if (value == 'eliminar') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                        value: 'editar',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 18),
                            SizedBox(width: 8),
                            Text('Editar'),
                          ],
                        ),
                      ),
                    if (onDelete != null)
                      const PopupMenuItem(
                        value: 'eliminar',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: Colors.redAccent,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Eliminar',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            evaluacion.nombre,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: p.titleColor,
            ),
          ),
          if (evaluacion.instrucciones != null &&
              evaluacion.instrucciones!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              evaluacion.instrucciones!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: p.subtitleColor),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                'Máx. ${evaluacion.puntajeMaximo.toStringAsFixed(0)} pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: p.subtitleColor,
                ),
              ),
              const Spacer(),
              Text(
                'Revisar entregas',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: accentText,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: accentText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({
    required this.label,
    required this.color,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border:
            outlined ? Border.all(color: color.withValues(alpha: 0.3)) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
