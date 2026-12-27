// screens/dashboard/docente/notas/notas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../tareas/docente_materia_tareas_inicial_screen.dart';
import '../widgets/docente_module_ui.dart';
import 'centralizador_notas_screen.dart';
import 'materia_notas_detalle_screen.dart';

/// Agrupa las filas de mis-materias (una por trimestre) en una sola card
/// por materia+paralelo, para que el docente no vea 3 cards casi idénticas.
class _GrupoMateria {
  final String materiaNombre;
  final String gradoNombre;
  final String paraleloNombre;
  final String? materiaColor;
  final List<MateriaDocenteNotas> trimestres;

  _GrupoMateria({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.paraleloNombre,
    required this.materiaColor,
    required this.trimestres,
  });

  bool get esInicial => trimestres.any(
        (m) =>
            m.modalidadEvaluacion == 'cualitativa' ||
            m.nivelNombre.toLowerCase().contains('inicial'),
      );

  String get nivelNombre =>
      trimestres.isNotEmpty ? trimestres.first.nivelNombre : '';

  /// Totales agregados de los 3 trimestres, para el resumen de la card.
  int get totalEstudiantes =>
      trimestres.isEmpty ? 0 : trimestres.first.totalEstudiantes;
  int get totalEvaluaciones =>
      trimestres.fold(0, (s, m) => s + m.totalEvaluaciones);
  int get totalNotas =>
      trimestres.fold(0, (s, m) => s + m.calificacionesRegistradas);
}

List<_GrupoMateria> _agrupar(List<MateriaDocenteNotas> materias) {
  final mapa = <String, _GrupoMateria>{};
  for (final m in materias) {
    final key = '${m.materiaNombre}|${m.gradoNombre}|${m.paraleloNombre}';
    mapa.putIfAbsent(
      key,
      () => _GrupoMateria(
        materiaNombre: m.materiaNombre,
        gradoNombre: m.gradoNombre,
        paraleloNombre: m.paraleloNombre,
        materiaColor: m.materiaColor,
        trimestres: [],
      ),
    );
    mapa[key]!.trimestres.add(m);
  }
  return mapa.values.toList();
}

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Calificaciones',
                subtitulo: 'Notas y dimensiones por curso',
                trailingIcon: Icons.grade_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(misMateriasNotasProvider),
                  child: materiasAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudo cargar tus materias.\n$e',
                      onRetry: () => ref.invalidate(misMateriasNotasProvider),
                    ),
                    data: (materias) {
                      if (materias.isEmpty) {
                        return const DocentePullToRefreshState(
                          icon: Icons.grading_rounded,
                          mensaje:
                              'No tenés materias asignadas para este período académico.',
                        );
                      }
                      final grupos = _agrupar(materias);
                      final totalEstudiantes = grupos.fold(
                        0,
                        (s, g) => s + g.totalEstudiantes,
                      );

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _CardCentralizadorInformes(
                            materias: materias,
                            grupos: grupos,
                          ),
                          const SizedBox(height: 6),
                          DocenteSectionHeader(
                            icon: Icons.grading_rounded,
                            titulo: 'Tus asignaturas',
                            countLabel:
                                '${grupos.length} cursos · $totalEstudiantes est.',
                          ),
                          const SizedBox(height: 12),
                          ...grupos.map(
                            (grupo) => _MateriaCard(grupo: grupo),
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

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.grupo});
  final _GrupoMateria grupo;

  void _abrirSelectorTrimestre(BuildContext context) {
    if (grupo.esInicial) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DocenteMateriaTareasInicialScreen(
            materia: grupo.trimestres.first,
            trimestres: grupo.trimestres,
          ),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MateriaNotasDetalleScreen(
          materia: grupo.trimestres.first,
          trimestres: grupo.trimestres,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final esInicial = grupo.esInicial;

    return DocenteSurfaceCard(
      highlighted: esInicial,
      onTap: () => _abrirSelectorTrimestre(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DocenteIconBox(
                icon: esInicial
                    ? Icons.child_care_rounded
                    : Icons.grading_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            grupo.materiaNombre,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: p.titleColor,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (esInicial) ...[
                          const SizedBox(width: 6),
                          const DocenteBadgePill(
                            label: 'Inicial · Cualitativa',
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${grupo.gradoNombre} "${grupo.paraleloNombre}"${grupo.nivelNombre.isNotEmpty ? ' · ${grupo.nivelNombre}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: accentText,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MiniStat(
                label: 'Estudiantes',
                valor: grupo.totalEstudiantes,
                color: const Color(0xFF3B82F6),
              ),
              _MiniStat(
                label: esInicial ? 'Prácticas' : 'Evaluaciones',
                valor: grupo.totalEvaluaciones,
                color: p.accent,
              ),
              if (!esInicial)
                _MiniStat(
                  label: 'Notas',
                  valor: grupo.totalNotas,
                  color: const Color(0xFF10B981),
                ),
              if (esInicial)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(
                      alpha: p.isDark ? 0.14 : 0.10,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(
                        alpha: p.isDark ? 0.28 : 0.20,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Cotejos / IA',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.isDark
                              ? Color.lerp(
                                  const Color(0xFF10B981),
                                  Colors.white,
                                  0.25,
                                )!
                              : const Color(0xFF047857),
                        ),
                      ),
                      Text(
                        'Libreta Cualitativa',
                        style: TextStyle(
                          fontSize: 10,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : p.accent.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Icon(
                Icons.calendar_view_month_outlined,
                size: 14,
                color: p.subtitleColor,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  grupo.trimestres.length == 1
                      ? grupo.trimestres.first.trimestreNombre ??
                          grupo.trimestres.first.periodoNombre
                      : (esInicial
                          ? 'Toca para abrir evaluación cualitativa'
                          : 'Toca para elegir el trimestre'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.subtitleColor,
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.valor,
    required this.color,
  });
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final valueColor = p.isDark
        ? Color.lerp(color, Colors.white, 0.22)!
        : Color.lerp(color, Colors.black, 0.16)!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: p.isDark ? 0.13 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.26 : 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$valor',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: valueColor,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardCentralizadorInformes extends StatelessWidget {
  const _CardCentralizadorInformes({
    required this.materias,
    required this.grupos,
  });

  final List<MateriaDocenteNotas> materias;
  final List<_GrupoMateria> grupos;

  void _abrirCentralizador(BuildContext context) {
    if (grupos.isEmpty) return;

    if (grupos.length == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CentralizadorNotasScreen(
            materias: materias,
            materiaInicialSeleccionada: grupos.first.trimestres.first,
          ),
        ),
      );
      return;
    }

    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    showModalBottomSheet(
      context: context,
      backgroundColor: p.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.subtitleColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.table_chart_rounded, color: accentText, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Centralizador por Curso',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.titleColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Selecciona el curso o paralelo para centralizar informes y notas:',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.subtitleColor,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: grupos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final g = grupos[i];
                      return ListTile(
                        tileColor: p.bgColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: p.isDark
                                ? Colors.white.withValues(alpha: 0.12)
                                : p.accent.withValues(alpha: 0.16),
                          ),
                        ),
                        leading: CircleAvatar(
                          backgroundColor: p.accent.withValues(alpha: 0.15),
                          child: Icon(
                            g.esInicial
                                ? Icons.child_care_rounded
                                : Icons.school_rounded,
                            color: accentText,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          '${g.gradoNombre} "${g.paraleloNombre}"',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: p.titleColor,
                          ),
                        ),
                        subtitle: Text(
                          '${g.materiaNombre} • ${g.nivelNombre}',
                          style: TextStyle(
                            fontSize: 12,
                            color: p.subtitleColor,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: accentText,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CentralizadorNotasScreen(
                                materias: materias,
                                materiaInicialSeleccionada: g.trimestres.first,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return DocenteSurfaceCard(
      highlighted: true,
      onTap: () => _abrirCentralizador(context),
      child: Row(
        children: [
          const DocenteIconBox(
            icon: Icons.auto_stories_rounded,
            size: 48,
            iconSize: 24,
            borderRadius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const DocenteBadgePill(label: 'CENTRALIZADOR'),
                const SizedBox(height: 6),
                Text(
                  'Centralizar Informes y Calificaciones',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Visualiza la sábana general consolidada y el estado de informes cualitativos por curso.',
                  style: TextStyle(
                    fontSize: 11.8,
                    height: 1.35,
                    color: p.subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_forward_rounded,
              color: accentText,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }
}
