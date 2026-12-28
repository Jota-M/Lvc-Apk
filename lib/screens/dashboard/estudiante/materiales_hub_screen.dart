import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materia_resumen.dart';
import '../../../providers/materiales_provider.dart';
import '../../../providers/materias_provider.dart';
import 'favoritos_tab.dart';
import 'materiales_list_view.dart';
import 'widgets/estudiante_module_ui.dart';

/// Paso 1 de "Materiales": igual que en "Mis Tareas", el estudiante elige
/// primero una materia y luego navega a [MateriaMaterialesScreen] para ver
/// directamente los materiales de esa materia (sin tabs).
class MaterialesHubScreen extends ConsumerWidget {
  const MaterialesHubScreen({super.key});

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
                titulo: 'Materiales',
                subtitulo: 'Selecciona una materia',
                actions: [
                  IconButton(
                    tooltip: 'Mis favoritos',
                    icon: const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFF59E0B),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const _FavoritosMaterialesScreen(),
                      ),
                    ),
                  ),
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
                          icon: Icons.folder_off_outlined,
                          mensaje: 'No tenés materias activas registradas.',
                        ),
                      );
                    }

                    final ordenadas = [...materias]..sort((a, b) {
                        final byMat =
                            b.totalMateriales.compareTo(a.totalMateriales);
                        if (byMat != 0) return byMat;
                        return a.materiaNombre
                            .toLowerCase()
                            .compareTo(b.materiaNombre.toLowerCase());
                      });

                    final totalMateriales = materias.fold<int>(
                      0,
                      (sum, m) => sum + m.totalMateriales,
                    );

                    return RefreshIndicator(
                      color: p.accent,
                      onRefresh: () async =>
                          ref.invalidate(misMateriasProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          SizedBox(
                            height: 36,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                EstudianteBadgePill(
                                  label:
                                      '$totalMateriales ${totalMateriales == 1 ? 'material' : 'materiales'}',
                                  icon: Icons.folder_rounded,
                                ),
                                const SizedBox(width: 8),
                                EstudianteBadgePill(
                                  label:
                                      '${materias.length} ${materias.length == 1 ? 'materia' : 'materias'}',
                                  color: p.subtitleColor,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          EstudianteSectionHeader(
                            icon: Icons.folder_rounded,
                            titulo: 'Tus materias',
                            countLabel: '${materias.length}',
                          ),
                          const SizedBox(height: 12),
                          ...ordenadas.map(
                            (m) => _MateriaMaterialesCard(materia: m),
                          ),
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

class _MateriaMaterialesCard extends StatelessWidget {
  const _MateriaMaterialesCard({required this.materia});

  final MateriaResumen materia;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = parseHexColor(materia.materiaColor, p.accent);
    final hasDocente = materia.docenteNombreCompleto.isNotEmpty;

    return EstudianteSurfaceCard(
      accentOverride: color,
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MateriaMaterialesScreen(materia: materia),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          EstudianteIconBox(
            icon: Icons.folder_rounded,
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
                  materia.materiaNombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: p.titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
                if (hasDocente) ...[
                  const SizedBox(height: 2),
                  Text(
                    materia.docenteNombreCompleto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    EstudianteBadgePill(
                      label: materia.totalMateriales > 0
                          ? '${materia.totalMateriales} ${materia.totalMateriales == 1 ? 'material' : 'materiales'}'
                          : 'Sin materiales',
                      color: materia.totalMateriales > 0
                          ? color
                          : p.subtitleColor,
                    ),
                    if (materia.totalTemas > 0)
                      EstudianteBadgePill(
                        label:
                            '${materia.temasCompletados}/${materia.totalTemas} temas',
                        color: p.subtitleColor,
                      ),
                    if (materia.trimestreNombre != null)
                      EstudianteBadgePill(
                        label: materia.trimestreNombre!,
                        color: color,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          EstudianteChevronCircle(color: color),
        ],
      ),
    );
  }
}

/// Paso 2 de "Materiales": lista directamente los materiales de la materia
/// seleccionada, sin tabs.
class MateriaMaterialesScreen extends ConsumerWidget {
  const MateriaMaterialesScreen({super.key, required this.materia});

  final MateriaResumen materia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final subtitulo = materia.docenteNombreCompleto.isNotEmpty
        ? materia.docenteNombreCompleto
        : 'Recursos y archivos';

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: materia.materiaNombre,
                subtitulo: subtitulo,
                actions: [
                  IconButton(
                    tooltip: 'Mis favoritos',
                    icon: const Icon(
                      Icons.star_rounded,
                      color: Color(0xFFF59E0B),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const _FavoritosMaterialesScreen(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: () => ref.invalidate(
                      materialesProvider((
                        asignacionDocenteId: materia.asignacionDocenteId,
                        temaId: null,
                      )),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: MaterialesListView(
                  asignacionDocenteId: materia.asignacionDocenteId,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoritosMaterialesScreen extends StatelessWidget {
  const _FavoritosMaterialesScreen();

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: const SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis Favoritos',
                subtitulo: 'Materiales guardados',
                trailingIcon: Icons.star_rounded,
              ),
              Expanded(child: FavoritosTab()),
            ],
          ),
        ),
      ),
    );
  }
}
