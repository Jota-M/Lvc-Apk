// lib/screens/dashboard/docente/estudiantes/mis_estudiantes_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/mis_estudiantes_docente.dart';
import '../../../../providers/mis_estudiantes_docente_provider.dart';
import 'estudiante_detalle_screen.dart';

class MisEstudiantesScreen extends ConsumerStatefulWidget {
  const MisEstudiantesScreen({super.key});

  @override
  ConsumerState<MisEstudiantesScreen> createState() => _MisEstudiantesScreenState();
}

class _MisEstudiantesScreenState extends ConsumerState<MisEstudiantesScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 350), () {
      ref.read(misEstudiantesFiltrosProvider.notifier).setSearch(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    final responseAsync = ref.watch(misEstudiantesListProvider);
    final filtros = ref.watch(misEstudiantesFiltrosProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mis Estudiantes',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misEstudiantesListProvider),
        child: responseAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        size: 54, color: theme.colorScheme.error),
                    const SizedBox(height: 12),
                    Text(
                      'No se pudo cargar la lista de estudiantes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$err',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => ref.invalidate(misEstudiantesListProvider),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (data) {
            final estudiantes = data.estudiantes;
            final cursos = data.cursos;
            final paginacion = data.paginacion;

            // Extraer cursos únicos para los filtros de grados y paralelos
            final Map<String, ({int gradoId, int paraleloId, String label})>
                opcionesCursos = {};
            for (final c in cursos) {
              final key = '${c.gradoId}-${c.paraleloId}';
              if (!opcionesCursos.containsKey(key)) {
                opcionesCursos[key] = (
                  gradoId: c.gradoId,
                  paraleloId: c.paraleloId,
                  label: '${c.gradoNombre} "${c.paraleloNombre}"',
                );
              }
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // ── Banner Resumen ──────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFFFACC15), Color(0xFFD97706)]
                          : const [Color(0xFF0288D1), Color(0xFF01579B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark
                                ? const Color(0xFFFACC15)
                                : const Color(0xFF0288D1))
                            .withValues(alpha: 0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.black : Colors.white)
                              .withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.groups_rounded,
                          size: 30,
                          color: isDark ? const Color(0xFF141414) : Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data.docenteNombre.isNotEmpty
                                  ? data.docenteNombre
                                  : 'Plantel Docente',
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF141414)
                                    : Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${paginacion.total} estudiante${paginacion.total == 1 ? '' : 's'} asignado${paginacion.total == 1 ? '' : 's'} a tus cursos',
                              style: TextStyle(
                                color: isDark
                                    ? const Color(0xFF141414)
                                        .withValues(alpha: 0.85)
                                    : Colors.white.withValues(alpha: 0.9),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ── Campo de Búsqueda ───────────────────────────────────────
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, código, CI o RUDE...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 21),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(misEstudiantesFiltrosProvider.notifier)
                                  .setSearch('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.35),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // ── Filtro por Cursos / Paralelos ───────────────────────────
                if (opcionesCursos.isNotEmpty) ...[
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _CursoFilterChip(
                          label: 'Todos los cursos',
                          isSelected: filtros.cursoKey == 'todos',
                          onTap: () => ref
                              .read(misEstudiantesFiltrosProvider.notifier)
                              .setCurso(null, null),
                          accent: accent,
                        ),
                        ...opcionesCursos.entries.map((entry) {
                          final item = entry.value;
                          final isSelected = filtros.cursoKey == entry.key;
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _CursoFilterChip(
                              label: item.label,
                              isSelected: isSelected,
                              onTap: () => ref
                                  .read(misEstudiantesFiltrosProvider.notifier)
                                  .setCurso(item.gradoId, item.paraleloId),
                              accent: accent,
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Contador de Resultados ──────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Text(
                          'ESTUDIANTES',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${paginacion.total}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (paginacion.totalPages > 1)
                      Text(
                        'Página ${paginacion.page} de ${paginacion.totalPages}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Lista de Estudiantes ────────────────────────────────────
                if (estudiantes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_off_rounded,
                            size: 52,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.35),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No se encontraron estudiantes',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Intenta con otro término de búsqueda o cambia el filtro de curso.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.5),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...estudiantes.map((estudiante) => _EstudianteCard(
                        estudiante: estudiante,
                        accent: accent,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EstudianteDetalleScreen(
                                estudianteId: estudiante.id,
                                initialNombre: estudiante.nombreCompleto,
                              ),
                            ),
                          );
                        },
                      )),

                // ── Paginación ──────────────────────────────────────────────
                if (paginacion.totalPages > 1) ...[
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: paginacion.page > 1
                            ? () => ref
                                .read(misEstudiantesFiltrosProvider.notifier)
                                .setPage(paginacion.page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        label: const Text('Anterior'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '${paginacion.page} / ${paginacion.totalPages}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: paginacion.page < paginacion.totalPages
                            ? () => ref
                                .read(misEstudiantesFiltrosProvider.notifier)
                                .setPage(paginacion.page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 20),
                        label: const Text('Siguiente'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CursoFilterChip extends StatelessWidget {
  const _CursoFilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.accent,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? accent
              : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.04)),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? accent
                : theme.dividerColor.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected
                ? (isDark ? Colors.black : Colors.white)
                : theme.colorScheme.onSurface.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

class _EstudianteCard extends StatelessWidget {
  const _EstudianteCard({
    required this.estudiante,
    required this.accent,
    required this.onTap,
  });

  final DocenteEstudianteItem estudiante;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border:
                  Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Fila superior: Avatar + Nombre + Código + Estado
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: 'estudiante_avatar_${estudiante.id}',
                      child: CircleAvatar(
                        radius: 26,
                        backgroundColor: accent.withValues(alpha: 0.2),
                        backgroundImage: estudiante.fotoUrl != null &&
                                estudiante.fotoUrl!.isNotEmpty
                            ? NetworkImage(estudiante.fotoUrl!)
                            : null,
                        child: (estudiante.fotoUrl == null ||
                                estudiante.fotoUrl!.isEmpty)
                            ? Text(
                                estudiante.iniciales,
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  estudiante.nombreCompleto,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15.5,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: estudiante.activo
                                      ? const Color(0xFF10B981)
                                          .withValues(alpha: 0.14)
                                      : Colors.grey.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  estudiante.activo ? 'Activo' : 'Inactivo',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: estudiante.activo
                                        ? const Color(0xFF10B981)
                                        : Colors.grey,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (estudiante.codigo.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    estudiante.codigo,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                    ),
                                  ),
                                ),
                              if (estudiante.cursosAsignados != null &&
                                  estudiante.cursosAsignados!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    estudiante.cursosAsignados!,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Divider(
                  height: 1,
                  color: theme.dividerColor.withValues(alpha: 0.12),
                ),
                const SizedBox(height: 10),

                // Datos rápidos: Edad, CI, Teléfono
                Row(
                  children: [
                    _DatoRapido(
                      icon: Icons.cake_outlined,
                      label: estudiante.edadTexto,
                    ),
                    const SizedBox(width: 14),
                    _DatoRapido(
                      icon: Icons.badge_outlined,
                      label: estudiante.ci != null && estudiante.ci!.isNotEmpty
                          ? 'CI: ${estudiante.ci}'
                          : 'Sin CI',
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _DatoRapido(
                        icon: Icons.phone_outlined,
                        label: estudiante.telefono != null &&
                                estudiante.telefono!.isNotEmpty
                            ? estudiante.telefono!
                            : 'Sin teléfono',
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Botón "Ver Perfil y Tutores"
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.person_search_rounded, size: 18),
                    label: const Text(
                      'Ver Perfil y Tutores',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: accent.withValues(alpha: 0.12),
                      foregroundColor: accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DatoRapido extends StatelessWidget {
  const _DatoRapido({
    required this.icon,
    required this.label,
    this.maxLines,
  });

  final IconData icon;
  final String label;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface.withValues(alpha: 0.65);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
            maxLines: maxLines,
            overflow: maxLines != null ? TextOverflow.ellipsis : null,
          ),
        ),
      ],
    );
  }
}
