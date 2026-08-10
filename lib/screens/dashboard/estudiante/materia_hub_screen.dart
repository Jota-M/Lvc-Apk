import 'package:flutter/material.dart';
import 'materiales_list_view.dart';
import 'notas_materia_tab.dart';
import 'temario_tab.dart';

/// Pantalla principal al tocar una materia: 3 pestañas — Temario,
/// Materiales y Notas — igual que CursoEstudiante.tsx en la web.
///
/// Las pestañas se cargan de forma "lazy": TabBarView monta los 3
/// widgets hijos al abrir la pantalla (dispararía 3 requests al mismo
/// tiempo), así que solo pedimos datos de una pestaña la primera vez
/// que el usuario realmente entra a ella.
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

class _MateriaHubScreenState extends State<MateriaHubScreen> with SingleTickerProviderStateMixin {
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
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.materiaNombre),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Temario'),
            Tab(text: 'Materiales'),
            Tab(text: 'Notas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          TemarioTab(gradoMateriaId: widget.gradoMateriaId, asignacionDocenteId: widget.asignacionDocenteId),
          _visitadas.contains(1)
              ? MaterialesListView(asignacionDocenteId: widget.asignacionDocenteId)
              : const _PestanaNoVisitada(),
          _visitadas.contains(2)
              ? NotasMateriaTab(gradoMateriaId: widget.gradoMateriaId, periodoEvaluacionId: widget.periodoEvaluacionId)
              : const _PestanaNoVisitada(),
        ],
      ),
    );
  }
}

class _PestanaNoVisitada extends StatelessWidget {
  const _PestanaNoVisitada();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}