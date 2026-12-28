import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materia_resumen.dart';
import '../../../providers/materias_provider.dart';
import 'favoritos_tab.dart';
import 'materiales_list_view.dart';
import 'temario_tab.dart';
import 'widgets/estudiante_module_ui.dart';

/// Sección "Materiales" — entrada independiente de "Mis Materias".
/// Selector de materia arriba + pestañas Materiales / Temario / Favoritos.
class MaterialesHubScreen extends ConsumerStatefulWidget {
  const MaterialesHubScreen({super.key});

  @override
  ConsumerState<MaterialesHubScreen> createState() =>
      _MaterialesHubScreenState();
}

class _MaterialesHubScreenState extends ConsumerState<MaterialesHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<int> _visitadas = {0};
  MateriaResumen? _seleccionada;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_visitadas.contains(_tabController.index)) {
        setState(() => _visitadas.add(_tabController.index));
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final materiasAsync = ref.watch(misMateriasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Materiales',
                subtitulo: 'Recursos, temario y favoritos',
                trailingIcon: Icons.folder_rounded,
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
                    _seleccionada ??= materias.first;
                    // Si la seleccionada ya no está en la lista (cambio de trimestre), reseteamos.
                    if (!materias.any(
                      (m) =>
                          m.asignacionDocenteId ==
                          _seleccionada!.asignacionDocenteId,
                    )) {
                      _seleccionada = materias.first;
                    }

                    return Column(
                      children: [
                        SizedBox(
                          height: 48,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                            itemCount: materias.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final m = materias[i];
                              final activo = m.asignacionDocenteId ==
                                  _seleccionada!.asignacionDocenteId;
                              return PadreFilterPill(
                                label: m.materiaNombre,
                                selected: activo,
                                onTap: () => setState(() => _seleccionada = m),
                              );
                            },
                          ),
                        ),
                        EstudianteSegmentedTabBar(
                          controller: _tabController,
                          tabs: [
                            estudianteSegmentedTab(
                              icon: Icons.folder_rounded,
                              label: 'Materiales',
                            ),
                            estudianteSegmentedTab(
                              icon: Icons.auto_stories_rounded,
                              label: 'Temario',
                            ),
                            estudianteSegmentedTab(
                              icon: Icons.star_rounded,
                              label: 'Favoritos',
                            ),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              MaterialesListView(
                                key: ValueKey(
                                  'mat-${_seleccionada!.asignacionDocenteId}',
                                ),
                                asignacionDocenteId:
                                    _seleccionada!.asignacionDocenteId,
                              ),
                              _visitadas.contains(1)
                                  ? TemarioTab(
                                      key: ValueKey(
                                        'tem-${_seleccionada!.gradoMateriaId}',
                                      ),
                                      gradoMateriaId:
                                          _seleccionada!.gradoMateriaId,
                                      asignacionDocenteId:
                                          _seleccionada!.asignacionDocenteId,
                                    )
                                  : const SizedBox.shrink(),
                              _visitadas.contains(2)
                                  ? const FavoritosTab()
                                  : const SizedBox.shrink(),
                            ],
                          ),
                        ),
                      ],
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
