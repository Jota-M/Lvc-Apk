// lib/screens/dashboard/docente/estudiantes/mis_estudiantes_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/mis_estudiantes_docente.dart';
import '../../../../providers/mis_estudiantes_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'estudiante_detalle_screen.dart';

class MisEstudiantesScreen extends ConsumerStatefulWidget {
  const MisEstudiantesScreen({super.key});

  @override
  ConsumerState<MisEstudiantesScreen> createState() =>
      _MisEstudiantesScreenState();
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
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    final responseAsync = ref.watch(misEstudiantesListProvider);
    final filtros = ref.watch(misEstudiantesFiltrosProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Mis Estudiantes',
                subtitulo: 'Alumnos y tutores asignados',
                trailingIcon: Icons.groups_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(misEstudiantesListProvider),
                  child: responseAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (err, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje:
                          'No se pudo cargar la lista de estudiantes.\n$err',
                      onRetry: () => ref.invalidate(misEstudiantesListProvider),
                    ),
                    data: (data) {
                      final estudiantes = data.estudiantes;
                      final cursos = data.cursos;
                      final paginacion = data.paginacion;

                      // Extraer cursos únicos para los filtros de grados y paralelos
                      final Map<String,
                          ({int gradoId, int paraleloId, String label})>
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
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          // ── Campo de Búsqueda ─────────────────────────────
                          DocenteSearchField(
                            controller: _searchController,
                            hintText: 'Buscar por nombre, código, CI o RUDE...',
                            onChanged: _onSearchChanged,
                            onClear: () {
                              _debounceTimer?.cancel();
                              ref
                                  .read(misEstudiantesFiltrosProvider.notifier)
                                  .setSearch('');
                            },
                          ),
                          const SizedBox(height: 12),

                          // ── Filtro por Cursos / Paralelos ─────────────────
                          if (opcionesCursos.isNotEmpty) ...[
                            SizedBox(
                              height: 38,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  PadreFilterPill(
                                    label: 'Todos los cursos',
                                    selected: filtros.cursoKey == 'todos',
                                    onTap: () => ref
                                        .read(
                                          misEstudiantesFiltrosProvider
                                              .notifier,
                                        )
                                        .setCurso(null, null),
                                  ),
                                  ...opcionesCursos.entries.map((entry) {
                                    final item = entry.value;
                                    final isSelected =
                                        filtros.cursoKey == entry.key;
                                    return Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: PadreFilterPill(
                                        label: item.label,
                                        selected: isSelected,
                                        onTap: () => ref
                                            .read(
                                              misEstudiantesFiltrosProvider
                                                  .notifier,
                                            )
                                            .setCurso(
                                              item.gradoId,
                                              item.paraleloId,
                                            ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // ── Encabezado y Contador ─────────────────────────
                          DocenteSectionHeader(
                            icon: Icons.groups_rounded,
                            titulo: 'Estudiantes',
                            countLabel: '${paginacion.total}',
                            trailing: paginacion.totalPages > 1
                                ? Text(
                                    'Página ${paginacion.page} de ${paginacion.totalPages}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.subtitleColor,
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),

                          // ── Lista de Estudiantes ──────────────────────────
                          if (estudiantes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: SelectorHijosStateCard(
                                icon: Icons.person_off_rounded,
                                mensaje:
                                    'No se encontraron estudiantes.\nIntenta con otro término o cambia el filtro de curso.',
                              ),
                            )
                          else
                            ...estudiantes.map(
                              (estudiante) => _EstudianteCard(
                                estudiante: estudiante,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => EstudianteDetalleScreen(
                                        estudianteId: estudiante.id,
                                        initialNombre:
                                            estudiante.nombreCompleto,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),

                          // ── Paginación ────────────────────────────────────
                          if (paginacion.totalPages > 1) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: paginacion.page > 1
                                      ? () => ref
                                          .read(
                                            misEstudiantesFiltrosProvider
                                                .notifier,
                                          )
                                          .setPage(paginacion.page - 1)
                                      : null,
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 20,
                                  ),
                                  label: const Text('Anterior'),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: p.cardBg,
                                    foregroundColor: accentText,
                                    side: BorderSide(
                                      color: p.accent.withValues(
                                        alpha: p.isDark ? 0.30 : 0.24,
                                      ),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                  ),
                                  child: Text(
                                    '${paginacion.page} / ${paginacion.totalPages}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: p.titleColor,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      paginacion.page < paginacion.totalPages
                                          ? () => ref
                                              .read(
                                                misEstudiantesFiltrosProvider
                                                    .notifier,
                                              )
                                              .setPage(paginacion.page + 1)
                                          : null,
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                  ),
                                  label: const Text('Siguiente'),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: p.cardBg,
                                    foregroundColor: accentText,
                                    side: BorderSide(
                                      color: p.accent.withValues(
                                        alpha: p.isDark ? 0.30 : 0.24,
                                      ),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstudianteCard extends StatelessWidget {
  const _EstudianteCard({
    required this.estudiante,
    required this.onTap,
  });

  final DocenteEstudianteItem estudiante;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final hasPhoto =
        estudiante.fotoUrl != null && estudiante.fotoUrl!.trim().isNotEmpty;

    return DocenteSurfaceCard(
      onTap: onTap,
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
                  backgroundColor: p.accent.withValues(
                    alpha: p.isDark ? 0.16 : 0.14,
                  ),
                  backgroundImage:
                      hasPhoto ? NetworkImage(estudiante.fotoUrl!) : null,
                  child: !hasPhoto
                      ? Text(
                          estudiante.iniciales,
                          style: TextStyle(
                            color: accentText,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            estudiante.nombreCompleto,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: p.titleColor,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        DocenteBadgePill(
                          label: estudiante.activo ? 'Activo' : 'Inactivo',
                          color: estudiante.activo
                              ? const Color(0xFF10B981)
                              : Colors.grey,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      children: [
                        if (estudiante.codigo.isNotEmpty)
                          DocenteBadgePill(
                            label: estudiante.codigo,
                            monospace: true,
                          ),
                        if (estudiante.cursosAsignados != null &&
                            estudiante.cursosAsignados!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.07)
                                  : const Color(0xFFF0F5FA),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              estudiante.cursosAsignados!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.subtitleColor,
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
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : p.accent.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 10),

          // Datos rápidos: Edad, CI, Teléfono
          Row(
            children: [
              _DatoRapido(
                icon: Icons.cake_outlined,
                label: estudiante.edadTexto,
              ),
              const SizedBox(width: 12),
              _DatoRapido(
                icon: Icons.badge_outlined,
                label: estudiante.ci != null && estudiante.ci!.isNotEmpty
                    ? 'CI: ${estudiante.ci}'
                    : 'Sin CI',
              ),
              const SizedBox(width: 12),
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

          // Botón tonal "Ver Perfil y Tutores"
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onTap,
              icon: const Icon(Icons.person_search_rounded, size: 18),
              label: const Text(
                'Ver Perfil y Tutores',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: p.accent.withValues(
                  alpha: p.isDark ? 0.16 : 0.11,
                ),
                foregroundColor: accentText,
                side: BorderSide(
                  color: p.accent.withValues(alpha: p.isDark ? 0.28 : 0.18),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ],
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
    final p = SelectorHijosPalette.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: p.subtitleColor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
            maxLines: maxLines,
            overflow: maxLines != null ? TextOverflow.ellipsis : null,
          ),
        ),
      ],
    );
  }
}
