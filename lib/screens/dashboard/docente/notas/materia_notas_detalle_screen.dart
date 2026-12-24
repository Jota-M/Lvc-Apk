// screens/dashboard/docente/notas/materia_notas_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../tareas/crear_evaluacion_ia_screen.dart';
import 'calificaciones_screen.dart';
import 'revisar_examen_screen.dart';
// import 'nueva_evaluacion_screen.dart';
import '../tareas/docente_materia_tareas_inicial_screen.dart';

class MateriaNotasDetalleScreen extends ConsumerStatefulWidget {
  const MateriaNotasDetalleScreen({
    super.key,
    required this.materia,
    this.trimestres,
  });

  final MateriaDocenteNotas materia;
  final List<MateriaDocenteNotas>? trimestres;

  @override
  ConsumerState<MateriaNotasDetalleScreen> createState() => _MateriaNotasDetalleScreenState();
}

class _MateriaNotasDetalleScreenState extends ConsumerState<MateriaNotasDetalleScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late MateriaDocenteNotas _materiaActiva;
  String _busquedaEstudiante = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _materiaActiva = widget.materia;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<MateriaDocenteNotas> get _listaTrimestres =>
      widget.trimestres != null && widget.trimestres!.isNotEmpty
          ? widget.trimestres!
          : [_materiaActiva];

  @override
  Widget build(BuildContext context) {
    final esInicial = _materiaActiva.modalidadEvaluacion == 'cualitativa' ||
        _materiaActiva.nivelNombre.toLowerCase().contains('inicial');

    if (esInicial) {
      return DocenteMateriaTareasInicialScreen(
        materia: _materiaActiva,
        trimestres: _listaTrimestres,
      );
    }

    final theme = Theme.of(context);
    // final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _materiaActiva.materiaNombre,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              '${_materiaActiva.gradoNombre} "${_materiaActiva.paraleloNombre}" · Planilla de Calificaciones',
              style: TextStyle(
                fontSize: 11.5,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primary,
          indicatorWeight: 3,
          labelColor: primary,
          unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(
              icon: Icon(Icons.table_chart_rounded, size: 20),
              text: 'General (3 Trimestres)',
            ),
            Tab(
              icon: Icon(Icons.view_agenda_rounded, size: 20),
              text: 'Por Dimensiones',
            ),
          ],
        ),
      ),
      floatingActionButton: null, // Calificaciones es solo para calificar
      /*
      floatingActionButton: _tabController.index == 1
          ? FloatingActionButton.extended(
              backgroundColor: primary,
              foregroundColor: isDark ? Colors.black : Colors.white,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => NuevaEvaluacionScreen(materia: _materiaActiva)),
                );
                ref.invalidate(
                  evaluacionesProvider((
                    asignacionId: _materiaActiva.asignacionId,
                    periodoEvaluacionId: _materiaActiva.periodoEvaluacionId,
                  )),
                );
                ref.invalidate(notasGeneralesDocenteProvider((
                  paraleloId: _materiaActiva.paraleloId,
                  materiaId: _materiaActiva.materiaId,
                  gradoMateriaId: _materiaActiva.gradoMateriaId,
                  asignacionId: _materiaActiva.asignacionId,
                  trimestres: _listaTrimestres,
                )));
              },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Nueva Evaluación', style: TextStyle(fontWeight: FontWeight.bold)),
              )
            : null,
      */
        body: TabBarView(
          controller: _tabController,
          children: [
            // TAB 1: General (Notas Finales de los 3 trimestres)
            _TabGeneral(
              materia: _materiaActiva,
              trimestres: _listaTrimestres,
              busqueda: _busquedaEstudiante,
              onBusquedaChanged: (v) => setState(() => _busquedaEstudiante = v),
              onIrADimensiones: () => _tabController.animateTo(1),
            ),

            // TAB 2: Por Dimensiones (Detallado con selector de trimestre)
            _TabDimensiones(
              materiaActiva: _materiaActiva,
              trimestres: _listaTrimestres,
              onTrimestreChanged: (trim) => setState(() => _materiaActiva = trim),
            ),
          ],
        ),
      );
    }
  }

  // ════════════════════════════════════════════════════════════════════════════
  // TAB 1: GENERAL (NOTAS FINALES DE LOS 3 TRIMESTRES)
  // ════════════════════════════════════════════════════════════════════════════

  class _TabGeneral extends ConsumerWidget {
    const _TabGeneral({
      required this.materia,
      required this.trimestres,
      required this.busqueda,
      required this.onBusquedaChanged,
      required this.onIrADimensiones,
    });

    final MateriaDocenteNotas materia;
    final List<MateriaDocenteNotas> trimestres;
    final String busqueda;
    final ValueChanged<String> onBusquedaChanged;
    final VoidCallback onIrADimensiones;

    @override
    Widget build(BuildContext context, WidgetRef ref) {
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;
      final primary = theme.colorScheme.primary;

      final param = (
        paraleloId: materia.paraleloId,
        materiaId: materia.materiaId,
        gradoMateriaId: materia.gradoMateriaId,
        asignacionId: materia.asignacionId,
        trimestres: trimestres,
      );

      final notasGeneralesAsync = ref.watch(notasGeneralesDocenteProvider(param));

      return RefreshIndicator(
        onRefresh: () async => ref.invalidate(notasGeneralesDocenteProvider(param)),
        child: notasGeneralesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 32),
                    Icon(Icons.warning_amber_rounded, color: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1), size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'No se pudieron sincronizar las notas generales',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Verifica tu conexión a internet o intenta nuevamente.',
                      style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                      ),
                      onPressed: () => ref.invalidate(notasGeneralesDocenteProvider(param)),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (listaEstudiantesNotas) {
            if (listaEstudiantesNotas.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 40),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.school_outlined, size: 48, color: primary),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Sin calificaciones registradas aún',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Aún no hay evaluaciones ni notas cargadas para esta materia.\nPuedes registrar evaluaciones en Ser, Saber, Hacer y Autoevaluación.',
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                            height: 1.4,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            foregroundColor: isDark ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: onIrADimensiones,
                          icon: const Icon(Icons.tune_rounded),
                          label: const Text('Ir a Evaluaciones por Dimensión', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            // Filtrar por búsqueda
            final filtrados = listaEstudiantesNotas.where((e) {
              if (busqueda.trim().isEmpty) return true;
              final query = busqueda.toLowerCase().trim();
              return e.nombreCompleto.toLowerCase().contains(query) || e.codigo.toLowerCase().contains(query);
            }).toList();

            // Métricas agregadas
            final conPromedio = listaEstudiantesNotas.where((e) => e.promedioFinal != null).toList();
            final promedioGeneral = conPromedio.isNotEmpty
                ? (conPromedio.fold<double>(0, (s, e) => s + e.promedioFinal!) / conPromedio.length).round()
                : null;
            final aprobadosCount = conPromedio.where((e) => (e.promedioFinal ?? 0) >= 51).length;
            final reprobadosCount = conPromedio.where((e) => (e.promedioFinal ?? 0) < 51).length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
              children: [
                // Barra de métricas resumen
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: isDark ? theme.colorScheme.surface : Colors.white,
                    border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _MiniKpi(
                        label: 'Estudiantes',
                        valor: '${listaEstudiantesNotas.length}',
                        color: primary,
                        icon: Icons.people_alt_rounded,
                      ),
                      const SizedBox(width: 8),
                      _MiniKpi(
                        label: 'Promedio Curso',
                        valor: promedioGeneral != null ? '$promedioGeneral pts' : '-',
                        color: const Color(0xFF3B82F6),
                        icon: Icons.analytics_rounded,
                      ),
                      const SizedBox(width: 8),
                      _MiniKpi(
                        label: 'Aprobados',
                        valor: '$aprobadosCount',
                        color: const Color(0xFF16A34A),
                        icon: Icons.check_circle_rounded,
                      ),
                      const SizedBox(width: 8),
                      _MiniKpi(
                        label: 'En Riesgo',
                        valor: '$reprobadosCount',
                        color: const Color(0xFFDC2626),
                        icon: Icons.warning_amber_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Buscador de estudiante
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Buscar estudiante por nombre o código...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: onBusquedaChanged,
                ),
                const SizedBox(height: 14),

                // Encabezado de la planilla
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Planilla Consolidada de Calificaciones',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                    Text(
                      '${trimestres.length} Trimestres',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (filtrados.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: Text('No se encontraron estudiantes con ese criterio.', style: TextStyle(color: Colors.grey)),
                    ),
                  )
                else
                  ...filtrados.map((est) => _EstudianteNotaCard(est: est, primary: primary)),
              ],
            );
          },
        ),
      );
    }
  }

  class _EstudianteNotaCard extends StatelessWidget {
    const _EstudianteNotaCard({required this.est, required this.primary});
    final EstudianteConsolidadoNota est;
    final Color primary;

  Widget _buildNotaChip(String periodo, double? nota) {
    final tieneNota = nota != null;
    final esAprobado = tieneNota && nota >= 51;

    Color bg;
    Color fg;
    if (!tieneNota) {
      bg = Colors.grey.withValues(alpha: 0.12);
      fg = Colors.grey;
    } else if (esAprobado) {
      bg = const Color(0xFF16A34A).withValues(alpha: 0.12);
      fg = const Color(0xFF16A34A);
    } else {
      bg = const Color(0xFFDC2626).withValues(alpha: 0.12);
      fg = const Color(0xFFDC2626);
    }

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(periodo, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(
              tieneNota ? nota.toStringAsFixed(0) : '-',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: fg),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final tieneFinal = est.promedioFinal != null;
    final finalAprobado = tieneFinal && (est.promedioFinal! >= 51);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isDark ? theme.colorScheme.surface : Colors.white,
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: primary.withValues(alpha: 0.15),
                child: Text(
                  est.nombreCompleto.isNotEmpty ? est.nombreCompleto[0] : 'E',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      est.nombreCompleto,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (est.codigo.isNotEmpty)
                      Text(
                        est.codigo,
                        style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                      ),
                  ],
                ),
              ),
              if (tieneFinal)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: finalAprobado
                        ? const Color(0xFF16A34A).withValues(alpha: 0.12)
                        : const Color(0xFFDC2626).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    finalAprobado ? 'Aprobado' : 'Reprobado',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: finalAprobado ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildNotaChip('1T', est.t1),
              const SizedBox(width: 6),
              _buildNotaChip('2T', est.t2),
              const SizedBox(width: 6),
              _buildNotaChip('3T', est.t3),
              const SizedBox(width: 8),
              // Casilla de promedio final
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text('FINAL', style: TextStyle(fontSize: 10, color: primary, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(
                        tieneFinal ? est.promedioFinal!.toStringAsFixed(0) : '-',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: primary),
                      ),
                    ],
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

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({required this.label, required this.valor, required this.color, required this.icon});
  final String label;
  final String valor;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 2),
            Text(valor, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: color)),
            Text(label, style: const TextStyle(fontSize: 9.5, color: Colors.grey, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// TAB 2: POR DIMENSIONES (DETALLADO CON SELECTOR DE TRIMESTRE)
// ════════════════════════════════════════════════════════════════════════════

class _TabDimensiones extends ConsumerWidget {
  const _TabDimensiones({
    required this.materiaActiva,
    required this.trimestres,
    required this.onTrimestreChanged,
  });

  final MateriaDocenteNotas materiaActiva;
  final List<MateriaDocenteNotas> trimestres;
  final ValueChanged<MateriaDocenteNotas> onTrimestreChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    final evaluacionesAsync = ref.watch(
      evaluacionesProvider((
        asignacionId: materiaActiva.asignacionId,
        periodoEvaluacionId: materiaActiva.periodoEvaluacionId,
      )),
    );

    return Column(
      children: [
        // Selector de Trimestre (Dropdown / Chips)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? theme.colorScheme.surface : Colors.white,
            border: Border(bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.15))),
          ),
          child: Row(
            children: [
              const Icon(Icons.event_note_rounded, size: 18, color: Colors.grey),
              const SizedBox(width: 8),
              const Text('Trimestre:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(width: 12),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: trimestres.map((trim) {
                      final activo = trim.periodoEvaluacionId == materiaActiva.periodoEvaluacionId;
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
                          onSelected: (selected) {
                            if (selected) onTrimestreChanged(trim);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Lista de dimensiones y evaluaciones
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(
              evaluacionesProvider((
                asignacionId: materiaActiva.asignacionId,
                periodoEvaluacionId: materiaActiva.periodoEvaluacionId,
              )),
            ),
            child: evaluacionesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(child: Text('Error al cargar evaluaciones: $e', style: const TextStyle(color: Colors.red))),
                ],
              ),
              data: (evaluaciones) {
                // Agrupamos por dimensión: SER, SAB, HAC, AUT
                final grupos = <CodigoDimension, List<Evaluacion>>{};
                for (final ev in evaluaciones) {
                  final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
                  grupos.putIfAbsent(dim, () => []).add(ev);
                }
                const orden = [CodigoDimension.ser, CodigoDimension.sab, CodigoDimension.hac, CodigoDimension.aut];

                if (evaluaciones.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 20),
                      Center(
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.rule_folder_outlined, size: 36, color: primary),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Sin evaluaciones en ${materiaActiva.trimestreNombre ?? materiaActiva.periodoNombre}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Aún no registraste evaluaciones para este período. Crea exámenes, trabajos o prácticas presionando el botón inferior.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Colors.grey),
                      ),
                      const SizedBox(height: 20),
                      // Estructura de las 4 dimensiones como guía
                      ...orden.map((d) {
                        final cfg = dimensionesConfig[d]!;
                        final col = Color(cfg.colorHex);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: col.withValues(alpha: 0.06),
                            border: Border.all(color: col.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(width: 4, height: 16, color: col),
                              const SizedBox(width: 8),
                              Text(cfg.label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: col)),
                              const Spacer(),
                              Text('${cfg.porcentaje}% de la nota', style: TextStyle(fontSize: 11, color: col, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        );
                      }),
                    ],
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
                  children: [
                    for (final dim in orden) ...[
                      _EncabezadoDimension(dim: dim),
                      const SizedBox(height: 8),
                      if (grupos[dim]?.isEmpty ?? true)
                        dim == CodigoDimension.aut
                            ? _CardAutoevaluacionAcciones(
                                materiaActiva: materiaActiva,
                                ref: ref,
                                esDark: isDark,
                              )
                            : Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade50,
                                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline_rounded, size: 16, color: Colors.grey),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Sin evaluaciones registradas en esta dimensión.',
                                      style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                    ),
                                  ],
                                ),
                              )
                      else ...[
                        ...grupos[dim]!.map((ev) => _EvaluacionTile(ev: ev)),
                        const SizedBox(height: 16),
                      ],
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _EncabezadoDimension extends StatelessWidget {
  const _EncabezadoDimension({required this.dim});
  final CodigoDimension dim;

  @override
  Widget build(BuildContext context) {
    final cfg = dimensionesConfig[dim]!;
    final color = Color(cfg.colorHex);
    return Row(
      children: [
        Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text('${cfg.label} (${cfg.porcentaje}%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color)),
        const Spacer(),
        Text(cfg.descripcion, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

class _EvaluacionTile extends StatelessWidget {
  const _EvaluacionTile({required this.ev});
  final Evaluacion ev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
    final color = Color(dimensionesConfig[dim]!.colorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CalificacionesScreen(evaluacion: ev)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              if (ev.tipo != null) Text(ev.tipo!.label.split(' ').first, style: const TextStyle(fontSize: 18)),
              if (ev.tipo != null) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ev.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    Text(
                      '${ev.tipo != null ? ev.tipo!.label.split(' ').skip(1).join(' ') : 'Evaluación'} · Máx. ${ev.puntajeMaximo.toStringAsFixed(0)} pts${ev.fecha != null ? ' · ${ev.fecha}' : ''}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              if (ev.esVirtual || ev.tipo == TipoEvaluacion.examen) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RevisarExamenScreen(evaluacion: ev)),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.quiz_rounded, size: 13, color: Color(0xFFF59E0B)),
                        SizedBox(width: 4),
                        Text('Revisar', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFF59E0B))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Ver notas', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardAutoevaluacionAcciones extends StatefulWidget {
  const _CardAutoevaluacionAcciones({
    required this.materiaActiva,
    required this.ref,
    required this.esDark,
  });

  final MateriaDocenteNotas materiaActiva;
  final WidgetRef ref;
  final bool esDark;

  @override
  State<_CardAutoevaluacionAcciones> createState() => _CardAutoevaluacionAccionesState();
}

class _CardAutoevaluacionAccionesState extends State<_CardAutoevaluacionAcciones> {
  bool _creando = false;

  Future<void> _crearYCalificarDirecto() async {
    setState(() => _creando = true);
    try {
      final dimensiones = await widget.ref.read(dimensionesProvider.future);
      final dimObj = dimensiones.firstWhere(
        (d) => d.codigo == CodigoDimension.aut,
        orElse: () => dimensiones.last,
      );
      final nuevaEv = await NotasDocenteService.crearEvaluacion(
        asignacionDocenteId: widget.materiaActiva.asignacionId,
        dimensionEvaluacionId: dimObj.id,
        periodoEvaluacionId: widget.materiaActiva.periodoEvaluacionId ?? 1,
        nombre: 'Autoevaluación · ${widget.materiaActiva.trimestreNombre ?? "Trimestre"}',
        tipo: TipoEvaluacion.tarea,
        descripcion: 'Registro de autoevaluación del estudiante (5% de la nota trimestral)',
        puntajeMaximo: 100,
        visibleParaPadres: true,
      );

      widget.ref.invalidate(evaluacionesProvider((
        asignacionId: widget.materiaActiva.asignacionId,
        periodoEvaluacionId: widget.materiaActiva.periodoEvaluacionId,
      )));

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CalificacionesScreen(evaluacion: nuevaEv)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al habilitar planilla: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _creando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const colAuto = Color(0xFF8B5CF6);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: colAuto.withValues(alpha: widget.esDark ? 0.08 : 0.05),
        border: Border.all(color: colAuto.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colAuto.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.psychology_outlined, color: colAuto, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Autoevaluación del Trimestre (5%)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    Text(
                      'Elige la modalidad más conveniente según tu tiempo:',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Botón 1: Rellenar rápido en planilla
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colAuto,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  ),
                  onPressed: _creando ? null : _crearYCalificarDirecto,
                  icon: _creando
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.flash_on_rounded, size: 16),
                  label: const Text('Rellenar Notas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              // Botón 2: Asignar para la casa con IA
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colAuto,
                    side: const BorderSide(color: colAuto),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CrearEvaluacionIaScreen(
                        materia: widget.materiaActiva,
                        dimensionInicial: CodigoDimension.aut,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                  label: const Text('Para Casa con IA', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
