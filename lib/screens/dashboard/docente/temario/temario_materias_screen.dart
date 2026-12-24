// screens/dashboard/docente/temario/temario_materias_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'temario_detalle_screen.dart';
import 'temario_inicial_screen.dart';

class TemarioMateriasScreen extends ConsumerStatefulWidget {
  const TemarioMateriasScreen({super.key});

  @override
  ConsumerState<TemarioMateriasScreen> createState() => _TemarioMateriasScreenState();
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final materiasAsync = ref.watch(misMateriasNotasProvider);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Temario y Planificación'),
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
            // Deduplicar por grado_materia_id (las materias se repiten por los 3 trimestres)
            final vistos = <int>{};
            final unicas = <MateriaDocenteNotas>[];
            for (final m in materias) {
              if (vistos.add(m.gradoMateriaId)) {
                unicas.add(m);
              }
            }

            // Conteo dinámico estricto por nivel educativo
            final countInicial = unicas.where(_esInicial).length;
            final countPrimaria = unicas.where(_esPrimaria).length;
            final countSecundaria = unicas.where(_esSecundaria).length;

            // Solo incluimos en la lista de filtros los niveles en los que el docente SÍ tiene materias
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

            // Filtrado por buscador y nivel
            final query = _searchController.text.trim().toLowerCase();
            final filtradas = unicas.where((m) {
              // Filtro por nivel (sólo si hay más de 1 nivel activo y no es 'todos')
              if (filtroNivelActivo == 'inicial' && !_esInicial(m)) return false;
              if (filtroNivelActivo == 'primaria' && !_esPrimaria(m)) return false;
              if (filtroNivelActivo == 'secundaria' && !_esSecundaria(m)) return false;

              // Filtro de texto
              if (query.isNotEmpty) {
                final matchMateria = m.materiaNombre.toLowerCase().contains(query);
                final matchGrado = m.gradoNombre.toLowerCase().contains(query);
                final matchParalelo = m.paraleloNombre.toLowerCase().contains(query);
                final matchNivel = m.nivelNombre.toLowerCase().contains(query);
                return matchMateria || matchGrado || matchParalelo || matchNivel;
              }

              return true;
            }).toList();

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // 1. BANNER INSTITUCIONAL
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: _HeaderBannerTemario(
                      totalMaterias: unicas.length,
                    ),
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

                // 3. FILTROS DE NIVEL (SÓLO SI TIENE MATERIAS EN MÁS DE 1 NIVEL)
                if (nivelesDisponibles.length > 1)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _FiltroChip(
                              label: 'Todas',
                              count: unicas.length,
                              isSelected: filtroNivelActivo == 'todos',
                              onTap: () => setState(() => _filtroNivel = 'todos'),
                            ),
                            ...nivelesDisponibles.map((n) {
                              return Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: _FiltroChip(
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

                // 4. LISTA DE MATERIAS O ESTADO VACÍO
                if (filtradas.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.auto_stories_outlined,
                            size: 56,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            unicas.isEmpty
                                ? 'No tienes materias asignadas'
                                : 'No se encontraron materias con ese filtro',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            unicas.isEmpty
                                ? 'Contacta a administración para verificar tus asignaciones académicas.'
                                : 'Intenta borrar el texto o cambiar el filtro de nivel.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final m = filtradas[index];
                          final esInicial = _esInicial(m);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _MateriaTemarioCard(
                              materia: m,
                              esInicial: esInicial,
                              isDark: isDark,
                              onTap: () {
                                if (esInicial) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TemarioInicialScreen(
                                        gradoMateriaId: m.gradoMateriaId,
                                        gradoId: m.gradoId,
                                        materiaNombre: m.materiaNombre,
                                        gradoNombre: m.gradoNombre,
                                        paraleloNombre: m.paraleloNombre,
                                        turnoNombre: m.turnoNombre,
                                        totalEstudiantes: m.totalEstudiantes,
                                      ),
                                    ),
                                  );
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => TemarioDetalleScreen(
                                        gradoMateriaId: m.gradoMateriaId,
                                        materiaNombre: m.materiaNombre,
                                        gradoNombre: m.gradoNombre,
                                        paraleloNombre: m.paraleloNombre,
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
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
    );
  }
}

// ── BANNER INSTITUCIONAL ───────────────────────────────────────────────────
class _HeaderBannerTemario extends StatelessWidget {
  const _HeaderBannerTemario({required this.totalMaterias});
  final int totalMaterias;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bannerGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [Color(0xFFFACC15), Color(0xFFD97706)]
          : const [Color(0xFF0288D1), Color(0xFF01579B)],
    );
    final bannerFg = isDark ? const Color(0xFF141414) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: bannerGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1)).withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: CircleAvatar(
              radius: 65,
              backgroundColor: bannerFg.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            right: 40,
            top: -25,
            child: CircleAvatar(
              radius: 45,
              backgroundColor: bannerFg.withValues(alpha: 0.05),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: bannerFg.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.auto_stories_rounded, color: bannerFg, size: 22),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: bannerFg.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: bannerFg.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      '$totalMaterias cursos',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: bannerFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Temario y Planificación',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: bannerFg,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Gestiona unidades temáticas, contenidos didácticos y actividades lúdicas para tus materias.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: bannerFg.withValues(alpha: isDark ? 0.85 : 0.9),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── FILTRO CHIP ────────────────────────────────────────────────────────────
class _FiltroChip extends StatelessWidget {
  const _FiltroChip({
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
    final primary = color ?? (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1));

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

// ── TARJETA DE MATERIA ─────────────────────────────────────────────────────
class _MateriaTemarioCard extends StatelessWidget {
  const _MateriaTemarioCard({
    required this.materia,
    required this.esInicial,
    required this.isDark,
    required this.onTap,
  });

  final MateriaDocenteNotas materia;
  final bool esInicial;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = esInicial
        ? (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1))
        : (isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1));

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: esInicial
                ? accentColor.withValues(alpha: 0.3)
                : theme.dividerColor.withValues(alpha: isDark ? 0.1 : 0.15),
            width: esInicial ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: (esInicial ? accentColor : accentColor)
                  .withValues(alpha: isDark ? 0.15 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Fila superior: Paralelo y Badges
            Row(
              children: [
                // Badge Paralelo
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                  ),
                  child: Text(
                    'Paralelo "${materia.paraleloNombre}"',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
                const Spacer(),
                // Badge Nivel Inicial si corresponde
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
                else if (materia.esTitular)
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
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Nombre de la Materia
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                          : const [Color(0xFF0288D1), Color(0xFF01579B)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Icon(
                      esInicial ? Icons.child_care_rounded : Icons.auto_stories_rounded,
                      color: isDark && !esInicial ? const Color(0xFF141414) : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        materia.materiaNombre,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${materia.gradoNombre} • ${materia.nivelNombre}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.black54,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Metadatos (Turno, Estudiantes) y Botón Gestionar
            Row(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      materia.turnoNombre,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(
                      Icons.groups_rounded,
                      size: 14,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${materia.totalEstudiantes} est.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white60 : Colors.black54,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    Text(
                      esInicial ? 'Actividades' : 'Gestionar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.arrow_forward_rounded, size: 14, color: accentColor),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}