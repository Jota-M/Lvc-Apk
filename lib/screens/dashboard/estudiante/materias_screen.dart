import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materia_resumen.dart';
import '../../../providers/materias_provider.dart';
import 'materia_hub_screen.dart';
import 'widgets/estudiante_module_ui.dart';

class MateriasScreen extends ConsumerWidget {
  const MateriasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final materiasAsync = ref.watch(misMateriasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis Materias',
                subtitulo: 'Cursos, temario y avance',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: () => ref.invalidate(misMateriasProvider),
                  ),
                ],
              ),
              Expanded(
                child: materiasAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async => ref.invalidate(misMateriasProvider),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudieron cargar las materias.\n$e',
                      onRetry: () => ref.invalidate(misMateriasProvider),
                    ),
                  ),
                  data: (materias) {
                    if (materias.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async =>
                            ref.invalidate(misMateriasProvider),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.auto_stories_outlined,
                          mensaje: 'No tenés materias activas registradas.',
                        ),
                      );
                    }
                    return RefreshIndicator(
                      color: p.accent,
                      onRefresh: () async =>
                          ref.invalidate(misMateriasProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          EstudianteSectionHeader(
                            icon: Icons.auto_stories_rounded,
                            titulo: 'Materias activas',
                            countLabel: '${materias.length}',
                          ),
                          const SizedBox(height: 12),
                          ...materias.map((m) => _MateriaCard(item: m)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _colorMateria(String? hex, Color fallback) {
  if (hex != null) {
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {}
  }
  return fallback;
}

Color _colorAsistencia(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.item});
  final MateriaResumen item;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorMateria(item.materiaColor, p.accent);
    final progreso =
        item.totalTemas == 0 ? 0.0 : item.temasCompletados / item.totalTemas;

    return EstudianteSurfaceCard(
      accentOverride: color,
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MateriaHubScreen(
            materiaNombre: item.materiaNombre,
            gradoMateriaId: item.gradoMateriaId,
            asignacionDocenteId: item.asignacionDocenteId,
            periodoEvaluacionId: item.periodoEvaluacionId,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EstudianteIconBox(
                icon: Icons.menu_book_rounded,
                color: color,
                size: 42,
                iconSize: 21,
                borderRadius: 13,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.materiaNombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: p.titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    if (item.docenteNombreCompleto.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.docenteNombreCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.2,
                          color: p.subtitleColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (item.notaFinal != null) ...[
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.notaFinal!.toStringAsFixed(1),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: (item.aprobado ?? false)
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                      ),
                    ),
                    Text(
                      'nota final',
                      style: TextStyle(
                        fontSize: 9.8,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(width: 10),
              EstudianteChevronCircle(color: color),
            ],
          ),
          const SizedBox(height: 14),
          // Progreso de temario
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progreso temario',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.subtitleColor,
                ),
              ),
              Text(
                '${item.temasCompletados}/${item.totalTemas} temas',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: p.isDark
                      ? Color.lerp(color, Colors.white, 0.24)
                      : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progreso.clamp(0, 1),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: p.isDark ? 0.16 : 0.10),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 12),
          // Pills inferiores: materiales, asistencia, trimestre
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              EstudianteBadgePill(
                icon: Icons.folder_outlined,
                label:
                    '${item.totalMateriales} material${item.totalMateriales == 1 ? '' : 'es'}',
                color: p.subtitleColor,
              ),
              if (item.asistenciasTotal > 0)
                EstudianteBadgePill(
                  icon: Icons.fact_check_outlined,
                  label:
                      '${item.porcentajeAsistencia.toStringAsFixed(0)}% asistencia',
                  color: _colorAsistencia(item.porcentajeAsistencia),
                ),
              if (item.trimestreNombre != null)
                EstudianteBadgePill(
                  icon: Icons.calendar_today_outlined,
                  label: item.trimestreNombre!,
                  color: color,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
