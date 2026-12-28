import 'package:flutter/material.dart';
import 'materiales_list_view.dart';
import 'notas_materia_tab.dart';
import 'temario_tab.dart';
import 'widgets/estudiante_module_ui.dart';

/// Pantalla principal al tocar una materia: 3 pestañas — Temario,
/// Materiales y Notas — con carga lazy para no disparar 3 requests simultáneos.
class MateriaHubScreen extends StatefulWidget {
  const MateriaHubScreen({
    super.key,
    required this.materiaNombre,
    required this.gradoMateriaId,
    required this.asignacionDocenteId,
    required this.periodoEvaluacionId,
  });

  final String materiaNombre;
  final int gradoMateriaId;
  final int asignacionDocenteId;
  final int? periodoEvaluacionId;

  @override
  State<MateriaHubScreen> createState() => _MateriaHubScreenState();
}

class _MateriaHubScreenState extends State<MateriaHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<int> _visitadas = {0};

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

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.materiaNombre,
                subtitulo: 'Temario, materiales y notas',
                trailingIcon: Icons.auto_stories_rounded,
              ),
              EstudianteSegmentedTabBar(
                controller: _tabController,
                tabs: [
                  estudianteSegmentedTab(
                    icon: Icons.auto_stories_rounded,
                    label: 'Temario',
                  ),
                  estudianteSegmentedTab(
                    icon: Icons.folder_rounded,
                    label: 'Materiales',
                  ),
                  estudianteSegmentedTab(
                    icon: Icons.grade_rounded,
                    label: 'Notas',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    TemarioTab(
                      gradoMateriaId: widget.gradoMateriaId,
                      asignacionDocenteId: widget.asignacionDocenteId,
                    ),
                    _visitadas.contains(1)
                        ? MaterialesListView(
                            asignacionDocenteId: widget.asignacionDocenteId,
                          )
                        : const _PestanaNoVisitada(),
                    _visitadas.contains(2)
                        ? NotasMateriaTab(
                            gradoMateriaId: widget.gradoMateriaId,
                            periodoEvaluacionId: widget.periodoEvaluacionId,
                          )
                        : const _PestanaNoVisitada(),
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

class _PestanaNoVisitada extends StatelessWidget {
  const _PestanaNoVisitada();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
