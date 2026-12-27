// screens/dashboard/docente/temario/temario_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'temario_detalle_screen.dart';
import 'temario_inicial_screen.dart';

class TemarioMateriasScreen extends ConsumerStatefulWidget {
  const TemarioMateriasScreen({super.key});

  @override
  ConsumerState<TemarioMateriasScreen> createState() =>
      _TemarioMateriasScreenState();
}

class _TemarioMateriasScreenState extends ConsumerState<TemarioMateriasScreen> {
  final _searchController = TextEditingController();
  String _filtroNivel = 'todos'; // 'todos' | 'inicial' | 'primaria' | 'secundaria'

  bool _esInicial(MateriaDocenteNotas m) {
    final n = m.nivelNombre.toLowerCase();
    final g = m.gradoNombre.toLowerCase();
    return m.esInicial ||
        n.contains('inicial') ||
        g.contains('inicial') ||
        g.contains('kinder') ||
        g.contains('nido');
  }

  bool _esPrimaria(MateriaDocenteNotas m) {
    if (_esInicial(m)) return false;
    final n = m.nivelNombre.toLowerCase();
    final g = m.gradoNombre.toLowerCase();
    return n.contains('primaria') || g.contains('primaria');
  }

  bool _esSecundaria(MateriaDocenteNotas m) {
    if (_esInicial(m)) return false;
    final n = m.nivelNombre.toLowerCase();
    final g = m.gradoNombre.toLowerCase();
    return n.contains('secundaria') || g.contains('secundaria');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Temario',
                subtitulo: 'Unidades y planificación',
                trailingIcon: Icons.auto_stories_rounded,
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
                      // Deduplicar por grado_materia_id (las materias se repiten por los 3 trimestres)
                      final vistos = <int>{};
                      final unicas = <MateriaDocenteNotas>[];
                      for (final m in materias) {
                        if (vistos.add(m.gradoMateriaId)) {
                          unicas.add(m);
                        }
                      }

                      if (unicas.isEmpty) {
                        return const DocentePullToRefreshState(
                          icon: Icons.auto_stories_outlined,
                          mensaje:
                              'No tienes materias asignadas.\nContacta a administración para verificar tus asignaciones académicas.',
                        );
                      }

                      // Conteo dinámico estricto por nivel educativo
                      final countInicial = unicas.where(_esInicial).length;
                      final countPrimaria = unicas.where(_esPrimaria).length;
                      final countSecundaria =
                          unicas.where(_esSecundaria).length;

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

                      // Filtrado por buscador y nivel
                      final query = _searchController.text.trim().toLowerCase();
                      final filtradas = unicas.where((m) {
                        if (filtroNivelActivo == 'inicial' && !_esInicial(m)) {
                          return false;
                        }
                        if (filtroNivelActivo == 'primaria' &&
                            !_esPrimaria(m)) {
                          return false;
                        }
                        if (filtroNivelActivo == 'secundaria' &&
                            !_esSecundaria(m)) {
                          return false;
                        }

                        if (query.isNotEmpty) {
                          final matchMateria =
                              m.materiaNombre.toLowerCase().contains(query);
                          final matchGrado =
                              m.gradoNombre.toLowerCase().contains(query);
                          final matchParalelo =
                              m.paraleloNombre.toLowerCase().contains(query);
                          final matchNivel =
                              m.nivelNombre.toLowerCase().contains(query);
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

                          // 2. FILTROS DE NIVEL (SOLO SI HAY MÁS DE 1)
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
                                      label: 'Todas (${unicas.length})',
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
                                icon: Icons.auto_stories_rounded,
                                titulo: 'Tus materias',
                                countLabel: '${filtradas.length}',
                              ),
                            ),
                          ),

                          // 4. LISTA DE MATERIAS O ESTADO VACÍO
                          if (filtradas.isEmpty)
                            const SliverFillRemaining(
                              hasScrollBody: false,
                              child: SelectorHijosStateCard(
                                icon: Icons.auto_stories_outlined,
                                mensaje:
                                    'No se encontraron materias con ese filtro.\nIntenta borrar el texto o cambiar de nivel.',
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final m = filtradas[index];
                                    final esInicial = _esInicial(m);

                                    return _MateriaTemarioCard(
                                      materia: m,
                                      esInicial: esInicial,
                                      onTap: () {
                                        if (esInicial) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  TemarioInicialScreen(
                                                gradoMateriaId:
                                                    m.gradoMateriaId,
                                                gradoId: m.gradoId,
                                                materiaNombre: m.materiaNombre,
                                                gradoNombre: m.gradoNombre,
                                                paraleloNombre:
                                                    m.paraleloNombre,
                                                turnoNombre: m.turnoNombre,
                                                totalEstudiantes:
                                                    m.totalEstudiantes,
                                              ),
                                            ),
                                          );
                                        } else {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  TemarioDetalleScreen(
                                                gradoMateriaId:
                                                    m.gradoMateriaId,
                                                materiaNombre: m.materiaNombre,
                                                gradoNombre: m.gradoNombre,
                                                paraleloNombre:
                                                    m.paraleloNombre,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                    );
                                  },
                                  childCount: filtradas.length,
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

class _MateriaTemarioCard extends StatelessWidget {
  const _MateriaTemarioCard({
    required this.materia,
    required this.esInicial,
    required this.onTap,
  });

  final MateriaDocenteNotas materia;
  final bool esInicial;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return DocenteSurfaceCard(
      highlighted: esInicial,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Fila superior: Paralelo y Badges
          Row(
            children: [
              Flexible(
                child: DocenteBadgePill(
                  label: 'Paralelo "${materia.paraleloNombre}"',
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
              else if (materia.esTitular)
                const Flexible(
                  child: DocenteBadgePill(
                    label: 'Titular',
                    icon: Icons.verified_rounded,
                    color: Color(0xFF10B981),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Nombre de la Materia
          Row(
            children: [
              DocenteIconBox(
                icon: esInicial
                    ? Icons.child_care_rounded
                    : Icons.auto_stories_rounded,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      materia.materiaNombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.titleColor,
                        height: 1.2,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${materia.gradoNombre} · ${materia.nivelNombre}',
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
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : p.accent.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 10),

          // Metadatos (Turno, Estudiantes) y Botón Gestionar
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 13.5, color: p.subtitleColor),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  materia.turnoNombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.8,
                    fontWeight: FontWeight.w600,
                    color: p.subtitleColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.groups_rounded, size: 14.5, color: p.subtitleColor),
              const SizedBox(width: 4),
              Text(
                '${materia.totalEstudiantes} est.',
                style: TextStyle(
                  fontSize: 11.8,
                  fontWeight: FontWeight.w600,
                  color: p.subtitleColor,
                ),
              ),
              const Spacer(),
              Text(
                esInicial ? 'Actividades' : 'Gestionar',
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
  }
}
