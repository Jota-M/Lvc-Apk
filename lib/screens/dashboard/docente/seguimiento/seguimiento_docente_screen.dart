// lib/screens/dashboard/docente/seguimiento/seguimiento_docente_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../providers/seguimiento_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'seguimiento_estudiantes_screen.dart';

/// Pantalla inicial de Seguimiento Pedagógico para el docente:
/// lista sus materias/cursos asignados para elegir a qué grupo registrar
/// o consultar observaciones de conducta y rendimiento.
class SeguimientoDocenteScreen extends ConsumerStatefulWidget {
  const SeguimientoDocenteScreen({super.key});

  @override
  ConsumerState<SeguimientoDocenteScreen> createState() =>
      _SeguimientoDocenteScreenState();
}

class _SeguimientoDocenteScreenState
    extends ConsumerState<SeguimientoDocenteScreen> {
  final _searchCtrl = TextEditingController();
  String _busqueda = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final asignacionesAsync = ref.watch(asignacionesSeguimientoProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Seguimiento Pedagógico',
                subtitulo: 'Selecciona una materia o curso',
                trailingIcon: Icons.psychology_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(asignacionesSeguimientoProvider),
                  child: asignacionesAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudo cargar tus asignaciones.\n$e',
                      onRetry: () =>
                          ref.invalidate(asignacionesSeguimientoProvider),
                    ),
                    data: (asignaciones) {
                      if (asignaciones.isEmpty) {
                        return const DocentePullToRefreshState(
                          icon: Icons.psychology_outlined,
                          mensaje:
                              'No tenés asignaciones activas para este período académico.',
                        );
                      }

                      final q = _busqueda.trim().toLowerCase();
                      final filtradas = asignaciones.where((a) {
                        if (q.isEmpty) return true;
                        return a.materiaNombre.toLowerCase().contains(q) ||
                            a.gradoNombre.toLowerCase().contains(q) ||
                            a.paraleloNombre.toLowerCase().contains(q) ||
                            a.turnoNombre.toLowerCase().contains(q);
                      }).toList();

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          DocenteSearchField(
                            controller: _searchCtrl,
                            hintText: 'Buscar por materia, grado o paralelo...',
                            onChanged: (v) => setState(() => _busqueda = v),
                            onClear: () => setState(() => _busqueda = ''),
                          ),
                          const SizedBox(height: 16),
                          DocenteSectionHeader(
                            icon: Icons.school_rounded,
                            titulo: 'Tus cursos',
                            countLabel: '${filtradas.length}',
                          ),
                          const SizedBox(height: 12),
                          if (filtradas.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: SelectorHijosStateCard(
                                icon: Icons.search_off_rounded,
                                mensaje:
                                    'No se encontraron cursos con esa búsqueda.',
                              ),
                            )
                          else
                            ...filtradas.map(
                              (a) => DocenteSurfaceCard(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        SeguimientoEstudiantesScreen(
                                      asignacion: a,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const DocenteIconBox(
                                      icon: Icons.psychology_rounded,
                                      color: Color(0xFF8B5CF6),
                                      size: 46,
                                      iconSize: 23,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            a.materiaNombre,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: p.titleColor,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              DocenteBadgePill(
                                                label:
                                                    '${a.gradoNombre} "${a.paraleloNombre}"',
                                              ),
                                              Text(
                                                '· ${a.turnoNombre}',
                                                style: TextStyle(
                                                  fontSize: 11.8,
                                                  fontWeight: FontWeight.w600,
                                                  color: p.subtitleColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.groups_rounded,
                                                size: 14,
                                                color: p.subtitleColor,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                '${a.totalEstudiantes} estudiante${a.totalEstudiantes == 1 ? '' : 's'}',
                                                style: TextStyle(
                                                  fontSize: 11.8,
                                                  fontWeight: FontWeight.w600,
                                                  color: p.subtitleColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: p.accent.withValues(
                                          alpha: p.isDark ? 0.16 : 0.12,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.chevron_right_rounded,
                                        color: accentText,
                                        size: 20,
                                      ),
                                    ),
                                  ],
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
