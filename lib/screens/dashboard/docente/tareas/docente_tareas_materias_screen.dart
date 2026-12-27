// screens/dashboard/docente/tareas/docente_tareas_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'docente_materia_tareas_inicial_screen.dart';
import 'docente_materia_tareas_screen.dart';

class _GrupoMateriaTareas {
  final String materiaNombre;
  final String gradoNombre;
  final String nivelNombre;
  final String paraleloNombre;
  final String? materiaColor;
  final bool esTitular;
  final List<MateriaDocenteNotas> trimestres;

  _GrupoMateriaTareas({
    required this.materiaNombre,
    required this.gradoNombre,
    required this.nivelNombre,
    required this.paraleloNombre,
    required this.materiaColor,
    required this.esTitular,
    required this.trimestres,
  });

  int get totalEstudiantes =>
      trimestres.isEmpty ? 0 : trimestres.first.totalEstudiantes;
  bool get esInicial =>
      nivelNombre.toLowerCase().contains('inicial') ||
      trimestres.any((t) => t.esInicial);
}

List<_GrupoMateriaTareas> _agrupar(List<MateriaDocenteNotas> materias) {
  final mapa = <String, _GrupoMateriaTareas>{};
  for (final m in materias) {
    final key = '${m.materiaNombre}|${m.gradoNombre}|${m.paraleloNombre}';
    mapa.putIfAbsent(
      key,
      () => _GrupoMateriaTareas(
        materiaNombre: m.materiaNombre,
        gradoNombre: m.gradoNombre,
        nivelNombre: m.nivelNombre,
        paraleloNombre: m.paraleloNombre,
        materiaColor: m.materiaColor,
        esTitular: m.esTitular,
        trimestres: [],
      ),
    );
    mapa[key]!.trimestres.add(m);
  }
  return mapa.values.toList();
}

class DocenteTareasMateriasScreen extends ConsumerStatefulWidget {
  const DocenteTareasMateriasScreen({super.key});

  @override
  ConsumerState<DocenteTareasMateriasScreen> createState() =>
      _DocenteTareasMateriasScreenState();
}

class _DocenteTareasMateriasScreenState
    extends ConsumerState<DocenteTareasMateriasScreen> {
  final _searchController = TextEditingController();
  String _filtroNivel = 'todos';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Tareas y Prácticas',
                subtitulo: 'Asigna y revisa entregas',
                trailingIcon: Icons.assignment_rounded,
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
                          icon: Icons.assignment_outlined,
                          mensaje:
                              'No tienes materias asignadas en este ciclo lectivo.',
                        );
                      }

                      final grupos = _agrupar(materias);

                      // Conteo dinámico de materias por nivel
                      final countInicial =
                          grupos.where((g) => g.esInicial).length;
                      final countPrimaria = grupos
                          .where((g) =>
                              g.nivelNombre.toLowerCase().contains('primaria') &&
                              !g.esInicial)
                          .length;
                      final countSecundaria = grupos
                          .where((g) =>
                              g.nivelNombre
                                  .toLowerCase()
                                  .contains('secundaria') &&
                              !g.esInicial)
                          .length;

                      final nivelesDisponibles =
                          <({String id, String label, int count})>[
                        if (countInicial > 0)
                          (
                            id: 'inicial',
                            label: 'Nivel Inicial',
                            count: countInicial,
                          ),
                        if (countPrimaria > 0)
                          (
                            id: 'primaria',
                            label: 'Primaria',
                            count: countPrimaria,
                          ),
                        if (countSecundaria > 0)
                          (
                            id: 'secundaria',
                            label: 'Secundaria',
                            count: countSecundaria,
                          ),
                      ];

                      final nivelValido = _filtroNivel == 'todos' ||
                          nivelesDisponibles.any((n) => n.id == _filtroNivel);
                      final filtroNivelActivo =
                          nivelValido ? _filtroNivel : 'todos';

                      // Filtrado
                      final query = _searchController.text.trim().toLowerCase();
                      final filtrados = grupos.where((g) {
                        if (filtroNivelActivo != 'todos') {
                          if (filtroNivelActivo == 'inicial' && !g.esInicial) {
                            return false;
                          }
                          if (filtroNivelActivo == 'primaria' &&
                              (!g.nivelNombre
                                      .toLowerCase()
                                      .contains('primaria') ||
                                  g.esInicial)) {
                            return false;
                          }
                          if (filtroNivelActivo == 'secundaria' &&
                              (!g.nivelNombre
                                      .toLowerCase()
                                      .contains('secundaria') ||
                                  g.esInicial)) {
                            return false;
                          }
                        }

                        if (query.isNotEmpty) {
                          final matchMateria =
                              g.materiaNombre.toLowerCase().contains(query);
                          final matchGrado =
                              g.gradoNombre.toLowerCase().contains(query);
                          final matchParalelo =
                              g.paraleloNombre.toLowerCase().contains(query);
                          final matchNivel =
                              g.nivelNombre.toLowerCase().contains(query);
                          return matchMateria ||
                              matchGrado ||
                              matchParalelo ||
                              matchNivel;
                        }

                        return true;
                      }).toList();

                      return CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          // 1. BUSCADOR
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                              child: DocenteSearchField(
                                controller: _searchController,
                                hintText:
                                    'Buscar por materia, grado o paralelo...',
                                onChanged: (_) => setState(() {}),
                                onClear: () => setState(() {}),
                              ),
                            ),
                          ),

                          // 2. FILTROS DINÁMICOS DE NIVEL (SOLO SI HAY MÁS DE 1)
                          if (nivelesDisponibles.length > 1)
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: 46,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 0, 16, 10),
                                  children: [
                                    PadreFilterPill(
                                      label: 'Todas (${grupos.length})',
                                      selected: filtroNivelActivo == 'todos',
                                      onTap: () => setState(
                                        () => _filtroNivel = 'todos',
                                      ),
                                    ),
                                    ...nivelesDisponibles.map(
                                      (n) => Padding(
                                        padding: const EdgeInsets.only(left: 8),
                                        child: PadreFilterPill(
                                          label: '${n.label} (${n.count})',
                                          selected: filtroNivelActivo == n.id,
                                          onTap: () => setState(
                                            () => _filtroNivel = n.id,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // 3. ENCABEZADO DE SECCIÓN
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                              child: DocenteSectionHeader(
                                icon: Icons.assignment_rounded,
                                titulo: 'Tus cursos',
                                countLabel: '${filtrados.length}',
                              ),
                            ),
                          ),

                          // 4. LISTADO DE CURSOS O ESTADO VACÍO
                          if (filtrados.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: SelectorHijosStateCard(
                                icon: Icons.assignment_outlined,
                                mensaje:
                                    'No se encontraron cursos con ese filtro.\nIntenta cambiar la búsqueda o el nivel.',
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final grupo = filtrados[index];
                                    final esInicial = grupo.esInicial;

                                    return DocenteSurfaceCard(
                                      highlighted: esInicial,
                                      onTap: () {
                                        if (esInicial) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  DocenteMateriaTareasInicialScreen(
                                                materia: grupo.trimestres.first,
                                                trimestres: grupo.trimestres,
                                                soloPracticas: true,
                                              ),
                                            ),
                                          );
                                        } else {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  DocenteMateriaTareasScreen(
                                                materia: grupo.trimestres.first,
                                                trimestres: grupo.trimestres,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: DocenteBadgePill(
                                                  label:
                                                      'Paralelo "${grupo.paraleloNombre}"',
                                                ),
                                              ),
                                              const Spacer(),
                                              if (esInicial)
                                                const Flexible(
                                                  child: DocenteBadgePill(
                                                    label: 'Nivel Inicial',
                                                    emoji: '🎨',
                                                  ),
                                                )
                                              else if (grupo.esTitular)
                                                const Flexible(
                                                  child: DocenteBadgePill(
                                                    label: 'Titular',
                                                    icon:
                                                        Icons.verified_rounded,
                                                    color: Color(0xFF10B981),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            children: [
                                              DocenteIconBox(
                                                icon: esInicial
                                                    ? Icons.child_care_rounded
                                                    : Icons.assignment_rounded,
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      grupo.materiaNombre,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: p.titleColor,
                                                        letterSpacing: -0.2,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      '${grupo.gradoNombre} · ${grupo.nivelNombre}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.2,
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
                                                ? Colors.white
                                                    .withValues(alpha: 0.08)
                                                : p.accent
                                                    .withValues(alpha: 0.10),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.groups_rounded,
                                                size: 15,
                                                color: p.subtitleColor,
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  '${grupo.totalEstudiantes} estudiantes',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w600,
                                                    color: p.subtitleColor,
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                esInicial
                                                    ? 'Ver Prácticas'
                                                    : 'Gestionar Tareas',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                  color: accentText,
                                                ),
                                              ),
                                              const SizedBox(width: 3),
                                              Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 14,
                                                color: accentText,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  childCount: filtrados.length,
                                ),
                              ),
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
