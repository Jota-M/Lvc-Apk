// screens/dashboard/docente/notas/centralizador_notas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../models/inicial_evaluacion_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../providers/inicial_evaluacion_provider.dart';
import '../tareas/docente_materia_tareas_inicial_screen.dart';
import 'materia_notas_detalle_screen.dart';
import '../widgets/docente_module_ui.dart';

class CentralizadorNotasScreen extends ConsumerStatefulWidget {
  const CentralizadorNotasScreen({
    super.key,
    required this.materias,
    this.materiaInicialSeleccionada,
  });

  final List<MateriaDocenteNotas> materias;
  final MateriaDocenteNotas? materiaInicialSeleccionada;

  @override
  ConsumerState<CentralizadorNotasScreen> createState() =>
      _CentralizadorNotasScreenState();
}

class _CentralizadorNotasScreenState
    extends ConsumerState<CentralizadorNotasScreen> {
  late List<MateriaDocenteNotas> _cursosUnicos;
  late MateriaDocenteNotas _cursoSeleccionado;
  int _trimestreIndex = 0;
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    // Agrupar cursos únicos por paralelo y materia
    final mapa = <String, MateriaDocenteNotas>{};
    for (final m in widget.materias) {
      mapa.putIfAbsent('${m.paraleloId}|${m.gradoMateriaId}', () => m);
    }
    _cursosUnicos = mapa.values.toList();
    _cursoSeleccionado =
        widget.materiaInicialSeleccionada ??
        (_cursosUnicos.isNotEmpty
            ? _cursosUnicos.first
            : widget.materias.first);
    _trimestreIndex = 0;
  }

  bool get _esInicial =>
      _cursoSeleccionado.modalidadEvaluacion == 'cualitativa' ||
      _cursoSeleccionado.nivelNombre.toLowerCase().contains('inicial');

  List<MateriaDocenteNotas> get _trimestresDelCurso => widget.materias
      .where(
        (m) =>
            m.paraleloId == _cursoSeleccionado.paraleloId &&
            m.gradoMateriaId == _cursoSeleccionado.gradoMateriaId,
      )
      .toList();

  MateriaDocenteNotas get _materiaActualTrimestre {
    final trs = _trimestresDelCurso;
    if (trs.isEmpty) return _cursoSeleccionado;
    if (_trimestreIndex >= 0 && _trimestreIndex < trs.length) {
      return trs[_trimestreIndex];
    }
    return trs.first;
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final isDark = p.isDark;
    final primary = p.accent;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Centralizador',
                subtitulo: 'Informes y notas por curso',
                trailingIcon: Icons.table_chart_rounded,
              ),
              // Selector de Curso / Paralelo
              _buildSelectorCurso(isDark, primary),

              // Selector de Trimestre
              _buildSelectorTrimestre(isDark, primary),

              // Contenido principal: Inicial vs Primaria/Secundaria
              Expanded(
                child: _esInicial
                    ? _buildCentralizadorInicial(isDark, primary)
                    : _buildCentralizadorRegular(isDark, primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSelectorCurso(bool isDark, Color primary) {
    if (_cursosUnicos.length <= 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF15181F) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.school_rounded, color: primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_cursoSeleccionado.gradoNombre} "${_cursoSeleccionado.paraleloNombre}" • ${_cursoSeleccionado.materiaNombre}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hayVariasMateriasEnParalelo = _cursosUnicos.any(
      (a) => _cursosUnicos.any(
        (b) =>
            a.paraleloId == b.paraleloId &&
            a.gradoMateriaId != b.gradoMateriaId,
      ),
    );

    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _cursosUnicos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final c = _cursosUnicos[index];
          final activo =
              c.paraleloId == _cursoSeleccionado.paraleloId &&
              c.gradoMateriaId == _cursoSeleccionado.gradoMateriaId;
          final label = hayVariasMateriasEnParalelo
              ? '${c.gradoNombre} "${c.paraleloNombre}" · ${c.materiaNombre}'
              : '${c.gradoNombre} "${c.paraleloNombre}"';
          return ChoiceChip(
            label: Text(label),
            selected: activo,
            onSelected: (val) {
              if (val) {
                setState(() {
                  _cursoSeleccionado = c;
                  _trimestreIndex = 0;
                });
              }
            },
            selectedColor: primary.withValues(alpha: 0.22),
            labelStyle: TextStyle(
              fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
              color: activo
                  ? (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1))
                  : (isDark ? Colors.white70 : Colors.black87),
              fontSize: 12.5,
            ),
            backgroundColor: isDark ? const Color(0xFF15181F) : Colors.white,
            side: BorderSide(
              color: activo
                  ? primary
                  : (isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0)),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectorTrimestre(bool isDark, Color primary) {
    final trimestres = _trimestresDelCurso;
    if (trimestres.length <= 1) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: List.generate(trimestres.length, (i) {
          final t = trimestres[i];
          final isSelected = i == _trimestreIndex;
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _trimestreIndex = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primary.withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  t.trimestreNombre ?? t.periodoNombre,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    fontSize: 12.5,
                    color: isSelected
                        ? (isDark ? Colors.black : Colors.white)
                        : (isDark ? Colors.white60 : Colors.black54),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CENTRALIZADOR NIVEL INICIAL (Informes Cualitativos)
  // ════════════════════════════════════════════════════════════════════════════

  Widget _buildCentralizadorInicial(bool isDark, Color primary) {
    final mat = _materiaActualTrimestre;
    final params = InformesInicialParams(
      paraleloId: mat.paraleloId,
      periodoId: mat.periodoEvaluacionId ?? 0,
    );

    final informesAsync = ref.watch(informesInicialProvider(params));

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(informesInicialProvider(params)),
      child: informesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  Icon(
                    Icons.error_outline_rounded,
                    color: Colors.red.shade400,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error al cargar informes: $e',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        ref.invalidate(informesInicialProvider(params)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ],
        ),
        data: (informes) {
          if (informes.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 40),
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.sentiment_dissatisfied_rounded,
                        size: 48,
                        color: primary,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No hay estudiantes registrados en este curso.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          final totalEst = informes.length;
          final publicados = informes
              .where((i) => i.estado == 'publicado')
              .length;
          final borradores = informes
              .where((i) => i.estado == 'borrador' && i.texto.isNotEmpty)
              .length;
          final pendientes = totalEst - publicados - borradores;

          final filtrados = informes.where((i) {
            if (_busqueda.trim().isEmpty) return true;
            return i.nombreEstudiante.toLowerCase().contains(
              _busqueda.toLowerCase().trim(),
            );
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Banner Resumen de Informes
              _buildResumenInformesInicial(
                isDark: isDark,
                primary: primary,
                total: totalEst,
                publicados: publicados,
                borradores: borradores,
                pendientes: pendientes,
                onIrAEvaluacionInicial: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DocenteMateriaTareasInicialScreen(
                        materia: mat,
                        trimestres: _trimestresDelCurso,
                        soloPracticas: false,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Buscador
              _buildBuscador(isDark),
              const SizedBox(height: 12),

              // Lista de Estudiantes con estado de informe
              ...filtrados.map(
                (inf) =>
                    _buildTarjetaInformeEstudiante(inf, isDark, primary, mat),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResumenInformesInicial({
    required bool isDark,
    required Color primary,
    required int total,
    required int publicados,
    required int borradores,
    required int pendientes,
    required VoidCallback onIrAEvaluacionInicial,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_stories_rounded, color: primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Estado de Informes Cualitativos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: primary,
                ),
                onPressed: onIrAEvaluacionInicial,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text(
                  'Redactar con IA',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildKpiChip(
                label: 'Total',
                valor: '$total',
                color: isDark ? Colors.white : Colors.black87,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Publicados',
                valor: '$publicados',
                color: const Color(0xFF16A34A),
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Borrador',
                valor: '$borradores',
                color: const Color(0xFFF59E0B),
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Pendientes',
                valor: '$pendientes',
                color: const Color(0xFFEF4444),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaInformeEstudiante(
    InformeCualitativo inf,
    bool isDark,
    Color primary,
    MateriaDocenteNotas mat,
  ) {
    Color badgeColor;
    String badgeText;
    IconData badgeIcon;

    if (inf.estado == 'publicado') {
      badgeColor = const Color(0xFF16A34A);
      badgeText = 'Publicado';
      badgeIcon = Icons.check_circle_rounded;
    } else if (inf.texto.isNotEmpty) {
      badgeColor = const Color(0xFFF59E0B);
      badgeText = 'Borrador';
      badgeIcon = Icons.edit_note_rounded;
    } else {
      badgeColor = const Color(0xFFEF4444);
      badgeText = 'Sin Informe';
      badgeIcon = Icons.pending_actions_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: badgeColor.withValues(alpha: 0.15),
                child: Text(
                  inf.nombreEstudiante.isNotEmpty
                      ? inf.nombreEstudiante[0].toUpperCase()
                      : 'E',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inf.nombreEstudiante,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    if (inf.codigoRude != null)
                      Text(
                        'RUDE: ${inf.codigoRude}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(badgeIcon, size: 13, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (inf.texto.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0A0A0A)
                    : const Color(0xFFF7FAFD),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Text(
                inf.texto,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: primary,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DocenteMateriaTareasInicialScreen(
                      materia: mat,
                      trimestres: _trimestresDelCurso,
                      soloPracticas: false,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: Text(
                inf.texto.isNotEmpty ? 'Editar Informe' : 'Generar Informe',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════════
  // CENTRALIZADOR REGULAR (Primaria / Secundaria - Sábana General)
  // ════════════════════════════════════════════════════════════════════════════

  Widget _buildCentralizadorRegular(bool isDark, Color primary) {
    final mat = _materiaActualTrimestre;
    final param = NotasGeneralesParam(
      paraleloId: mat.paraleloId,
      materiaId: mat.materiaId,
      gradoMateriaId: mat.gradoMateriaId,
      asignacionId: mat.asignacionId,
      trimestres: _trimestresDelCurso,
    );

    final notasGeneralesAsync = ref.watch(notasGeneralesDocenteProvider(param));

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(notasGeneralesDocenteProvider(param)),
      child: notasGeneralesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Column(
                children: [
                  const SizedBox(height: 32),
                  Icon(Icons.warning_amber_rounded, color: primary, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    'No se pudo sincronizar el centralizador',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        ref.invalidate(notasGeneralesDocenteProvider(param)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ],
        ),
        data: (estudiantes) {
          if (estudiantes.isEmpty) {
            return ListView(
              padding: const EdgeInsets.all(24),
              children: const [
                SizedBox(height: 40),
                Center(
                  child: Text(
                    'No hay registros de calificaciones para este curso.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          }

          final filtrados = estudiantes.where((e) {
            if (_busqueda.trim().isEmpty) return true;
            return e.nombreCompleto.toLowerCase().contains(
                  _busqueda.toLowerCase().trim(),
                ) ||
                e.codigo.toLowerCase().contains(_busqueda.toLowerCase().trim());
          }).toList();

          final conPromedio = estudiantes
              .where((e) => e.promedioFinal != null)
              .toList();
          final promedioGeneral = conPromedio.isNotEmpty
              ? (conPromedio.fold<double>(0, (s, e) => s + e.promedioFinal!) /
                        conPromedio.length)
                    .round()
              : null;
          final aprobados = conPromedio
              .where((e) => (e.promedioFinal ?? 0) >= 51)
              .length;
          final reprobados = conPromedio
              .where((e) => (e.promedioFinal ?? 0) < 51)
              .length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // KPI General Card
              _buildResumenRegular(
                isDark: isDark,
                primary: primary,
                total: estudiantes.length,
                aprobados: aprobados,
                reprobados: reprobados,
                promedio: promedioGeneral,
                onVerPlanillaMateria: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MateriaNotasDetalleScreen(
                        materia: mat,
                        trimestres: _trimestresDelCurso,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Buscador
              _buildBuscador(isDark),
              const SizedBox(height: 12),

              // Lista Sábana Estudiantes
              ...filtrados.map(
                (est) =>
                    _buildTarjetaEstudianteConsolidado(est, isDark, primary),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResumenRegular({
    required bool isDark,
    required Color primary,
    required int total,
    required int aprobados,
    required int reprobados,
    required int? promedio,
    required VoidCallback onVerPlanillaMateria,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.table_chart_rounded, color: primary, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Sábana Consolidada Anual',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: primary,
                ),
                onPressed: onVerPlanillaMateria,
                icon: const Icon(Icons.grading_rounded, size: 18),
                label: const Text(
                  'Ver Planilla',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildKpiChip(
                label: 'Alumnos',
                valor: '$total',
                color: isDark ? Colors.white : Colors.black87,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Aprobados',
                valor: '$aprobados',
                color: const Color(0xFF16A34A),
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Reprobados',
                valor: '$reprobados',
                color: const Color(0xFFEF4444),
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                label: 'Promedio',
                valor: promedio != null ? '$promedio' : '--',
                color: (promedio ?? 0) >= 51
                    ? const Color(0xFF16A34A)
                    : const Color(0xFFEF4444),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaEstudianteConsolidado(
    EstudianteConsolidadoNota est,
    bool isDark,
    Color primary,
  ) {
    final aprobado = (est.promedioFinal ?? 0) >= 51;
    final colorEstado = est.promedioFinal != null
        ? (aprobado ? const Color(0xFF16A34A) : const Color(0xFFEF4444))
        : (isDark ? Colors.white38 : Colors.black38);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: primary.withValues(alpha: 0.14),
            child: Text(
              est.nombreCompleto.isNotEmpty
                  ? est.nombreCompleto[0].toUpperCase()
                  : 'E',
              style: TextStyle(fontWeight: FontWeight.bold, color: primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  est.nombreCompleto,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _buildTrimestrePill('T1', est.t1, isDark),
                    const SizedBox(width: 6),
                    _buildTrimestrePill('T2', est.t2, isDark),
                    const SizedBox(width: 6),
                    _buildTrimestrePill('T3', est.t3, isDark),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colorEstado.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorEstado.withValues(alpha: 0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  est.promedioFinal != null
                      ? est.promedioFinal!.toStringAsFixed(0)
                      : '--',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: colorEstado,
                  ),
                ),
                Text(
                  est.promedioFinal != null
                      ? (aprobado ? 'Aprobado' : 'Reprobado')
                      : 'Pendiente',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: colorEstado,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrimestrePill(String label, double? nota, bool isDark) {
    final color = nota != null
        ? (nota >= 51 ? const Color(0xFF16A34A) : const Color(0xFFEF4444))
        : (isDark ? Colors.white38 : Colors.black38);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0A0A0A) : const Color(0xFFF0F5FA),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: ${nota != null ? nota.toStringAsFixed(0) : '-'}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  Widget _buildKpiChip({
    required String label,
    required String valor,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              valor,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBuscador(bool isDark) {
    return TextField(
      onChanged: (val) => setState(() => _busqueda = val),
      decoration: InputDecoration(
        hintText: 'Buscar estudiante por nombre...',
        hintStyle: TextStyle(
          fontSize: 13,
          color: isDark ? Colors.white38 : Colors.black38,
        ),
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        filled: true,
        fillColor: isDark ? const Color(0xFF15181F) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
          ),
        ),
      ),
    );
  }
}
