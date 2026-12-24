// screens/dashboard/docente/tareas/docente_tareas_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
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

  int get totalEstudiantes => trimestres.isEmpty ? 0 : trimestres.first.totalEstudiantes;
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
    final materiasAsync = ref.watch(misMateriasNotasProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Gestión de Tareas y Prácticas'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      'No se pudo cargar tus materias',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(misMateriasNotasProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (materias) {
            if (materias.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(40),
                children: const [
                  Center(
                    child: Text(
                      'No tienes materias asignadas en este ciclo lectivo.',
                      style: TextStyle(color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              );
            }

            final grupos = _agrupar(materias);

            // Conteo dinámico de materias por nivel
            final countInicial = grupos.where((g) => g.esInicial).length;
            final countPrimaria = grupos.where((g) => g.nivelNombre.toLowerCase().contains('primaria') && !g.esInicial).length;
            final countSecundaria = grupos.where((g) => g.nivelNombre.toLowerCase().contains('secundaria') && !g.esInicial).length;

            final nivelesDisponibles = <({String id, String label, String? emoji, int count, Color? color})>[
              if (countInicial > 0)
                (id: 'inicial', label: 'Nivel Inicial', emoji: '🎨', count: countInicial, color: isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)),
              if (countPrimaria > 0)
                (id: 'primaria', label: 'Primaria', emoji: null, count: countPrimaria, color: null),
              if (countSecundaria > 0)
                (id: 'secundaria', label: 'Secundaria', emoji: null, count: countSecundaria, color: null),
            ];

            final nivelValido = _filtroNivel == 'todos' || nivelesDisponibles.any((n) => n.id == _filtroNivel);
            final filtroNivelActivo = nivelValido ? _filtroNivel : 'todos';

            // Filtrado
            final query = _searchController.text.trim().toLowerCase();
            final filtrados = grupos.where((g) {
              if (filtroNivelActivo != 'todos') {
                if (filtroNivelActivo == 'inicial' && !g.esInicial) return false;
                if (filtroNivelActivo == 'primaria' && (!g.nivelNombre.toLowerCase().contains('primaria') || g.esInicial)) return false;
                if (filtroNivelActivo == 'secundaria' && (!g.nivelNombre.toLowerCase().contains('secundaria') || g.esInicial)) return false;
              }

              if (query.isNotEmpty) {
                final matchMateria = g.materiaNombre.toLowerCase().contains(query);
                final matchGrado = g.gradoNombre.toLowerCase().contains(query);
                final matchParalelo = g.paraleloNombre.toLowerCase().contains(query);
                final matchNivel = g.nivelNombre.toLowerCase().contains(query);
                return matchMateria || matchGrado || matchParalelo || matchNivel;
              }

              return true;
            }).toList();

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // 1. BANNER INSTITUCIONAL CABECERA
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: _HeaderBannerTareas(totalCursos: grupos.length),
                  ),
                ),

                // 2. BUSCADOR
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Buscar por materia, grado o paralelo...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.dividerColor.withValues(alpha: isDark ? 0.1 : 0.2),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.dividerColor.withValues(alpha: isDark ? 0.1 : 0.2),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. FILTROS DINÁMICOS DE NIVEL (SÓLO SI TIENE MÁS DE 1 NIVEL)
                if (nivelesDisponibles.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FiltroChipTareas(
                              label: 'Todas',
                              count: grupos.length,
                              isSelected: filtroNivelActivo == 'todos',
                              onTap: () => setState(() => _filtroNivel = 'todos'),
                            ),
                            ...nivelesDisponibles.map((n) {
                              return Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _FiltroChipTareas(
                                  label: n.label,
                                  emoji: n.emoji,
                                  count: n.count,
                                  isSelected: filtroNivelActivo == n.id,
                                  color: n.color,
                                  onTap: () => setState(() => _filtroNivel = n.id),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 4. LISTADO DE CURSOS O ESTADO VACÍO
                if (filtrados.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 56,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No se encontraron cursos con ese filtro',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Intenta cambiar el término de búsqueda o el nivel seleccionado.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final grupo = filtrados[index];
                          final esInicial = grupo.esInicial;
                          final accentColor = isDark
                              ? const Color(0xFFFACC15)
                              : const Color(0xFF0288D1);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () {
                                if (esInicial) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => DocenteMateriaTareasInicialScreen(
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
                                      builder: (_) => DocenteMateriaTareasScreen(
                                        materia: grupo.trimestres.first,
                                        trimestres: grupo.trimestres,
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: accentColor.withValues(alpha: isDark ? 0.35 : 0.25),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accentColor.withValues(alpha: isDark ? 0.18 : 0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: accentColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                                          ),
                                          child: Text(
                                            'Paralelo "${grupo.paraleloNombre}"',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: accentColor,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        if (esInicial)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: accentColor.withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Text('🎨', style: TextStyle(fontSize: 10)),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Nivel Inicial',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: accentColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        else if (grupo.esTitular)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.verified_rounded, size: 12, color: Colors.green),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Titular',
                                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.green),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: isDark ? const [Color(0xFFFACC15), Color(0xFFD97706)] : const [Color(0xFF0288D1), Color(0xFF01579B)],
                                            ),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            esInicial ? Icons.child_care_rounded : Icons.assignment_rounded,
                                            color: isDark ? const Color(0xFF141414) : Colors.white,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                grupo.materiaNombre,
                                                style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${grupo.gradoNombre} · ${grupo.nivelNombre}',
                                                style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),

                                    Row(
                                      children: [
                                        Icon(Icons.groups_rounded, size: 15, color: isDark ? Colors.white54 : Colors.black45),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${grupo.totalEstudiantes} estudiantes',
                                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.black54),
                                        ),
                                        const Spacer(),
                                        Row(
                                          children: [
                                            Text(
                                              esInicial ? 'Ver Prácticas' : 'Gestionar Tareas',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accentColor),
                                            ),
                                            const SizedBox(width: 3),
                                            Icon(Icons.arrow_forward_rounded, size: 14, color: accentColor),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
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
    );
  }
}

// ── BANNER CABECERA TAREAS ─────────────────────────────────────────────────
class _HeaderBannerTareas extends StatelessWidget {
  const _HeaderBannerTareas({required this.totalCursos});
  final int totalCursos;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFFFACC15), Color(0xFFD97706)]
              : const [Color(0xFF0288D1), Color(0xFF01579B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.assignment_turned_in_rounded,
                  color: isDark ? const Color(0xFF141414) : Colors.white,
                  size: 22,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isDark ? Colors.black : Colors.white).withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  '$totalCursos cursos',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDark ? const Color(0xFF141414) : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Gestión de Tareas y Prácticas',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFF141414) : Colors.white,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Asigna consignas, prácticas lúdicas para Inicial, fechas de entrega y revisa el progreso de tus estudiantes.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: isDark ? const Color(0xFF141414).withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

// ── FILTRO CHIP TAREAS ─────────────────────────────────────────────────────
class _FiltroChipTareas extends StatelessWidget {
  const _FiltroChipTareas({
    required this.label,
    this.emoji,
    required this.count,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  final String label;
  final String? emoji;
  final int count;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = color ?? theme.colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: isDark ? 0.25 : 0.15)
              : (isDark ? const Color(0xFF1E293B) : Colors.white),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primary : theme.dividerColor.withValues(alpha: 0.15),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (emoji != null) ...[
              Text(emoji!, style: const TextStyle(fontSize: 13)),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: isSelected ? primary : (isDark ? Colors.white70 : Colors.black87),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? primary.withValues(alpha: 0.2)
                    : Colors.grey.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? primary : (isDark ? Colors.white60 : Colors.black54),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
