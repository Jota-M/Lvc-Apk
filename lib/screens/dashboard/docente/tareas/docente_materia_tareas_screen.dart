// screens/dashboard/docente/tareas/docente_materia_tareas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';

import 'docente_tarea_detalle_screen.dart';
import 'nueva_tarea_screen.dart';

enum _FiltroTareas { todas, vigentes, finalizadas }

class DocenteMateriaTareasScreen extends ConsumerStatefulWidget {
  const DocenteMateriaTareasScreen({
    super.key,
    required this.materia,
    required this.trimestres,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas> trimestres;

  @override
  ConsumerState<DocenteMateriaTareasScreen> createState() => _DocenteMateriaTareasScreenState();
}

class _DocenteMateriaTareasScreenState extends ConsumerState<DocenteMateriaTareasScreen> {
  late MateriaDocenteNotas _materiaActiva;
  _FiltroTareas _filtro = _FiltroTareas.todas;

  @override
  void initState() {
    super.initState();
    _materiaActiva = widget.materia;
  }

  void _refrescar() {
    ref.invalidate(
      evaluacionesProvider((
        asignacionId: _materiaActiva.asignacionId,
        periodoEvaluacionId: _materiaActiva.periodoEvaluacionId,
      )),
    );
  }

  bool _esVigente(Evaluacion ev) {
    if (ev.fechaLimite == null) return true;
    try {
      final limite = DateTime.parse(ev.fechaLimite!);
      final ahora = DateTime.now();
      return limite.isAfter(ahora) || limite.day == ahora.day;
    } catch (_) {
      return true;
    }
  }

  Future<void> _crearTarea() async {
    final creada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevaTareaScreen(materia: _materiaActiva),
      ),
    );
    if (creada == true) _refrescar();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final evaluacionesAsync = ref.watch(
      evaluacionesProvider((
        asignacionId: _materiaActiva.asignacionId,
        periodoEvaluacionId: _materiaActiva.periodoEvaluacionId,
      )),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_materiaActiva.materiaNombre, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            Text(
              '${_materiaActiva.gradoNombre} "${_materiaActiva.paraleloNombre}" · Tareas Escolares',
              style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
            ),
          ],
        ),
        bottom: widget.trimestres.length > 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(46),
                child: Container(
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: widget.trimestres.map((trim) {
                        final activo = trim.periodoEvaluacionId == _materiaActiva.periodoEvaluacionId;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(trim.trimestreNombre ?? trim.periodoNombre),
                            selected: activo,
                            selectedColor: primary,
                            labelStyle: TextStyle(
                              color: activo ? (isDark ? Colors.black : Colors.white) : theme.colorScheme.onSurface,
                              fontWeight: activo ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12,
                            ),
                            onSelected: (_) => setState(() => _materiaActiva = trim),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              )
            : null,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: isDark ? const Color(0xFF141414) : Colors.white,
        onPressed: _crearTarea,
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Nueva Tarea', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _refrescar(),
        child: evaluacionesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(child: Text('Error al cargar tareas: $e', style: const TextStyle(color: Colors.red))),
            ],
          ),
          data: (todasEvaluaciones) {
            // Filtramos evaluaciones que correspondan a tarea o examen virtual
            final tareas = todasEvaluaciones.where((ev) {
              final esTipoTarea = ev.tipo == TipoEvaluacion.tarea;
              final esExamenVirtual = ev.tipo == TipoEvaluacion.examen;
              final nombreIndicaTarea = ev.nombre.toLowerCase().contains('tarea') ||
                  ev.nombre.toLowerCase().contains('práctica') ||
                  ev.nombre.toLowerCase().contains('practica') ||
                  ev.nombre.toLowerCase().contains('cuestionario') ||
                  ev.nombre.toLowerCase().contains('evaluación') ||
                  ev.nombre.toLowerCase().contains('evaluacion') ||
                  ev.nombre.toLowerCase().contains('actividad');
              return esTipoTarea || esExamenVirtual || nombreIndicaTarea || ev.instrucciones != null;
            }).toList();

            // Conteo por estado
            final vigentes = tareas.where(_esVigente).toList();
            final finalizadas = tareas.where((e) => !_esVigente(e)).toList();

            // Filtrado por estado
            final tareasPorEstado = tareas.where((ev) {
              if (_filtro == _FiltroTareas.vigentes) return _esVigente(ev);
              if (_filtro == _FiltroTareas.finalizadas) return !_esVigente(ev);
              return true;
            }).toList();


            return Column(
              children: [
                // ── Barra de Filtros: Estado ──────────
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark ? theme.colorScheme.surface : Colors.white,
                    border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.12))),
                  ),
                  child: Row(
                    children: [
                      _FiltroChip(
                        label: 'Todas (${tareas.length})',
                        selected: _filtro == _FiltroTareas.todas,
                        onTap: () => setState(() => _filtro = _FiltroTareas.todas),
                      ),
                      const SizedBox(width: 8),
                      _FiltroChip(
                        label: 'Vigentes (${vigentes.length})',
                        selected: _filtro == _FiltroTareas.vigentes,
                        onTap: () => setState(() => _filtro = _FiltroTareas.vigentes),
                      ),
                      const SizedBox(width: 8),
                      _FiltroChip(
                        label: 'Finalizadas (${finalizadas.length})',
                        selected: _filtro == _FiltroTareas.finalizadas,
                        onTap: () => setState(() => _filtro = _FiltroTareas.finalizadas),
                      ),
                    ],
                  ),
                ),

                // ── Lista de Tareas ─────────────────
                Expanded(
                  child: tareasPorEstado.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(32),
                          children: [
                            const SizedBox(height: 40),
                            Center(
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.assignment_outlined, size: 40, color: primary),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              tareas.isEmpty
                                  ? 'No tienes tareas asignadas en este curso'
                                  : 'No hay tareas con el filtro seleccionado',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tareas.isEmpty
                                  ? 'Presiona "Nueva Tarea" para publicar una práctica o tarea escolar.'
                                  : 'Prueba cambiando el filtro de estado.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                            if (tareas.isEmpty) ...[
                              const SizedBox(height: 24),
                              Center(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    foregroundColor: isDark ? const Color(0xFF141414) : Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                  onPressed: () async {
                                    final creada = await Navigator.push<bool>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => NuevaTareaScreen(materia: _materiaActiva),
                                      ),
                                    );
                                    if (creada == true) _refrescar();
                                  },
                                  icon: const Icon(Icons.add_task_rounded),
                                  label: const Text('Crear Primera Tarea'),
                                ),
                              ),
                            ],
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                          itemCount: tareasPorEstado.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final ev = tareasPorEstado[index];
                            return _TareaDocenteCard(
                              evaluacion: ev,
                              materia: _materiaActiva,
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DocenteTareaDetalleScreen(
                                      evaluacion: ev,
                                      materia: _materiaActiva,
                                    ),
                                  ),
                                );
                                _refrescar();
                              },
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}


class _FiltroChip extends StatelessWidget {
  const _FiltroChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? primary : theme.dividerColor.withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            color: selected
                ? (isDark ? Colors.black : Colors.white)
                : theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

class _TareaDocenteCard extends StatelessWidget {
  const _TareaDocenteCard({
    required this.evaluacion,
    required this.materia,
    required this.onTap,
  });

  final Evaluacion evaluacion;
  final MateriaDocenteNotas materia;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dim = evaluacion.dimensionCodigo ?? CodigoDimension.hac;
    final dimCfg = dimensionesConfig[dim]!;
    final dimColor = Color(dimCfg.colorHex);

    String plazoTexto = 'Sin fecha límite';
    Color plazoColor = Colors.grey;
    if (evaluacion.fechaLimite != null) {
      try {
        final limite = DateTime.parse(evaluacion.fechaLimite!);
        final ahora = DateTime.now();
        final diffDias = limite.difference(ahora).inDays;
        if (limite.isBefore(ahora)) {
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

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isDark ? theme.colorScheme.surface : Colors.white,
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: dimColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    dimCfg.label,
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: dimColor),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: plazoColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.timer_outlined, size: 12, color: plazoColor),
                      const SizedBox(width: 4),
                      Text(
                        plazoTexto,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: plazoColor),
                      ),
                    ],
                  ),
                ),
                if (evaluacion.tipo == TipoEvaluacion.examen) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_rounded, size: 11, color: Color(0xFF7C3AED)),
                        SizedBox(width: 3),
                        Text(
                          'Virtual IA',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF7C3AED)),
                        ),
                      ],
                    ),
                  ),
                ],
                const Spacer(),
                if (evaluacion.fotoUrl != null) ...[
                  const Icon(Icons.attach_file_rounded, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                ],
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: evaluacion.visibleParaPadres
                        ? const Color(0xFF16A34A).withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        evaluacion.visibleParaPadres ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                        size: 11,
                        color: evaluacion.visibleParaPadres ? const Color(0xFF16A34A) : Colors.grey,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        evaluacion.visibleParaPadres ? 'Visible' : 'Oculto',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: evaluacion.visibleParaPadres ? const Color(0xFF16A34A) : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                if (evaluacion.permiteEntregaArchivo) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0288D1).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFF0288D1).withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_upload_rounded, size: 11, color: Color(0xFF0288D1)),
                        SizedBox(width: 3),
                        Text(
                          'Entrega digital',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0288D1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Text(
              evaluacion.nombre,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            if (evaluacion.instrucciones != null && evaluacion.instrucciones!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                evaluacion.instrucciones!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Práctica asignada',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey),
                ),
                Row(
                  children: [
                    Text(
                      'Revisar entregas',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: theme.colorScheme.primary),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.primary),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


