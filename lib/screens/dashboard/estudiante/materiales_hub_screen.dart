import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/materia_resumen.dart';
import '../../../providers/materias_provider.dart';
import 'favoritos_tab.dart';
import 'materiales_list_view.dart';
import 'temario_tab.dart';

/// Sección "Materiales" — entrada independiente de "Mis Materias".
/// Selector de materia arriba + pestañas Materiales / Temario / Favoritos,
/// igual que EstudianteMateriales.tsx en la web.
class MaterialesHubScreen extends ConsumerStatefulWidget {
  const MaterialesHubScreen({super.key});

  @override
  ConsumerState<MaterialesHubScreen> createState() => _MaterialesHubScreenState();
}

class _MaterialesHubScreenState extends ConsumerState<MaterialesHubScreen> with SingleTickerProviderStateMixin {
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
    final materiasAsync = ref.watch(misMateriasProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      appBar: AppBar(title: const Text('Materiales')),
      body: materiasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar materias: $e')),
        data: (materias) {
          if (materias.isEmpty) {
            return const Center(child: Text('No tenés materias activas registradas.'));
          }
          _seleccionada ??= materias.first;
          // Si la seleccionada ya no está en la lista (cambio de trimestre), reseteamos.
          if (!materias.any((m) => m.asignacionDocenteId == _seleccionada!.asignacionDocenteId)) {
            _seleccionada = materias.first;
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: materias.map((m) {
                      final activo = m.asignacionDocenteId == _seleccionada!.asignacionDocenteId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m.materiaNombre),
                          selected: activo,
                          selectedColor: marca.withValues(alpha: isDark ? 0.28 : 0.15),
                          side: BorderSide(color: activo ? marca : Theme.of(context).dividerColor),
                          labelStyle: TextStyle(
                            color: activo ? marca : null,
                            fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                          ),
                          onSelected: (_) => setState(() => _seleccionada = m),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Materiales'),
                  Tab(text: 'Temario'),
                  Tab(text: 'Favoritos'),
                ],
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    MaterialesListView(
                      key: ValueKey('mat-${_seleccionada!.asignacionDocenteId}'),
                      asignacionDocenteId: _seleccionada!.asignacionDocenteId,
                    ),
                    _visitadas.contains(1)
                        ? TemarioTab(
                      key: ValueKey('tem-${_seleccionada!.gradoMateriaId}'),
                      gradoMateriaId: _seleccionada!.gradoMateriaId,
                      asignacionDocenteId: _seleccionada!.asignacionDocenteId,
                    )
                        : const SizedBox.shrink(),
                    _visitadas.contains(2) ? const FavoritosTab() : const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}