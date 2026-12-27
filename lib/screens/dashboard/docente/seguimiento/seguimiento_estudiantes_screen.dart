// lib/screens/dashboard/docente/seguimiento/seguimiento_estudiantes_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../models/seguimiento_docente.dart';
import '../../../../providers/seguimiento_docente_provider.dart';
import '../widgets/docente_module_ui.dart';
import 'seguimiento_estudiante_detalle_screen.dart';

enum _FiltroSeguimiento { todos, urgentes, atencion, sinLeer }

/// Lista de estudiantes de una asignación docente con su resumen de
/// observaciones (urgentes, atención, informativas y no leídas).
class SeguimientoEstudiantesScreen extends ConsumerStatefulWidget {
  const SeguimientoEstudiantesScreen({
    super.key,
    required this.asignacion,
  });

  final AsignacionDocente asignacion;

  @override
  ConsumerState<SeguimientoEstudiantesScreen> createState() =>
      _SeguimientoEstudiantesScreenState();
}

class _SeguimientoEstudiantesScreenState
    extends ConsumerState<SeguimientoEstudiantesScreen> {
  final _searchCtrl = TextEditingController();
  String _busqueda = '';
  _FiltroSeguimiento _filtro = _FiltroSeguimiento.todos;

  ResumenAsignacionParams get _params => ResumenAsignacionParams(
        asignacionDocenteId: widget.asignacion.asignacionId,
        periodoAcademicoId: widget.asignacion.periodoAcademicoId,
      );

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final resumenAsync = ref.watch(resumenSeguimientoAsignacionProvider(_params));

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.asignacion.materiaNombre,
                subtitulo:
                    '${widget.asignacion.gradoNombre} "${widget.asignacion.paraleloNombre}" · Seguimiento',
                trailingIcon: Icons.groups_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async => ref.invalidate(
                    resumenSeguimientoAsignacionProvider(_params),
                  ),
                  child: resumenAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje:
                          'No se pudo cargar el resumen de seguimiento.\n$e',
                      onRetry: () => ref.invalidate(
                        resumenSeguimientoAsignacionProvider(_params),
                      ),
                    ),
                    data: (resumen) {
                      if (resumen.isEmpty) {
                        return const DocentePullToRefreshState(
                          icon: Icons.person_off_rounded,
                          mensaje:
                              'No hay estudiantes registrados en esta materia.',
                        );
                      }

                      final cntUrgentes =
                          resumen.where((e) => e.urgentes > 0).length;
                      final cntAtencion =
                          resumen.where((e) => e.requierenAtencion > 0).length;
                      final cntSinLeer =
                          resumen.where((e) => e.noAcusados > 0).length;

                      final q = _busqueda.trim().toLowerCase();
                      final filtrados = resumen.where((est) {
                        if (_filtro == _FiltroSeguimiento.urgentes &&
                            est.urgentes == 0) {
                          return false;
                        }
                        if (_filtro == _FiltroSeguimiento.atencion &&
                            est.requierenAtencion == 0) {
                          return false;
                        }
                        if (_filtro == _FiltroSeguimiento.sinLeer &&
                            est.noAcusados == 0) {
                          return false;
                        }
                        if (q.isEmpty) return true;
                        return est.estudianteNombres
                                .toLowerCase()
                                .contains(q) ||
                            est.estudianteApellidos
                                .toLowerCase()
                                .contains(q) ||
                            est.estudianteCodigo.toLowerCase().contains(q);
                      }).toList();

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          DocenteSearchField(
                            controller: _searchCtrl,
                            hintText: 'Buscar estudiante por nombre o código...',
                            onChanged: (v) => setState(() => _busqueda = v),
                            onClear: () => setState(() => _busqueda = ''),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 38,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                PadreFilterPill(
                                  label: 'Todos (${resumen.length})',
                                  selected: _filtro == _FiltroSeguimiento.todos,
                                  onTap: () => setState(
                                    () => _filtro = _FiltroSeguimiento.todos,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Urgentes ($cntUrgentes)',
                                  activeColor: const Color(0xFFDC2626),
                                  selected:
                                      _filtro == _FiltroSeguimiento.urgentes,
                                  onTap: () => setState(
                                    () => _filtro = _FiltroSeguimiento.urgentes,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Atención ($cntAtencion)',
                                  activeColor: const Color(0xFFD97706),
                                  selected:
                                      _filtro == _FiltroSeguimiento.atencion,
                                  onTap: () => setState(
                                    () => _filtro = _FiltroSeguimiento.atencion,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Sin leer ($cntSinLeer)',
                                  activeColor: const Color(0xFF7C3AED),
                                  selected:
                                      _filtro == _FiltroSeguimiento.sinLeer,
                                  onTap: () => setState(
                                    () => _filtro = _FiltroSeguimiento.sinLeer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          DocenteSectionHeader(
                            icon: Icons.groups_rounded,
                            titulo: 'Estudiantes',
                            countLabel: '${filtrados.length}',
                          ),
                          const SizedBox(height: 12),
                          if (filtrados.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 12),
                              child: SelectorHijosStateCard(
                                icon: Icons.filter_list_off_rounded,
                                mensaje:
                                    'No hay estudiantes que coincidan con ese filtro.',
                              ),
                            )
                          else
                            ...filtrados.map(
                              (est) => _EstudianteSeguimientoCard(
                                estudiante: est,
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          SeguimientoEstudianteDetalleScreen(
                                        estudiante: est,
                                        asignacion: widget.asignacion,
                                      ),
                                    ),
                                  );
                                  if (mounted) {
                                    ref.invalidate(
                                      resumenSeguimientoAsignacionProvider(
                                        _params,
                                      ),
                                    );
                                  }
                                },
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

class _EstudianteSeguimientoCard extends StatelessWidget {
  const _EstudianteSeguimientoCard({
    required this.estudiante,
    required this.onTap,
  });

  final ResumenEstudianteAsignacion estudiante;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final tieneUrgente = estudiante.urgentes > 0;
    final tieneAtencion = estudiante.requierenAtencion > 0;

    final accentOverride = tieneUrgente
        ? const Color(0xFFDC2626)
        : (tieneAtencion ? const Color(0xFFD97706) : null);
    final avatarColor = accentOverride ?? p.accent;
    final avatarTextColor = accentOverride == null
        ? (p.isDark ? p.accent : p.accentDark)
        : (p.isDark
            ? Color.lerp(avatarColor, Colors.white, 0.25)!
            : Color.lerp(avatarColor, Colors.black, 0.15)!);

    return DocenteSurfaceCard(
      highlighted: tieneUrgente || tieneAtencion,
      accentOverride: accentOverride,
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: avatarColor.withValues(
              alpha: p.isDark ? 0.18 : 0.14,
            ),
            child: Text(
              estudiante.iniciales,
              style: TextStyle(
                color: avatarTextColor,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  estudiante.nombreCompleto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  estudiante.estudianteCodigo,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontFamily: 'monospace',
                    color: p.subtitleColor,
                  ),
                ),
                const SizedBox(height: 7),
                if (estudiante.totalObs == 0)
                  const DocenteBadgePill(
                    label: 'Sin observaciones',
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      if (estudiante.urgentes > 0)
                        DocenteBadgePill(
                          label: '${estudiante.urgentes} urgente${estudiante.urgentes == 1 ? '' : 's'}',
                          color: const Color(0xFFDC2626),
                          icon: Icons.error_rounded,
                        ),
                      if (estudiante.requierenAtencion > 0)
                        DocenteBadgePill(
                          label: '${estudiante.requierenAtencion} atención',
                          color: const Color(0xFFD97706),
                          icon: Icons.warning_amber_rounded,
                        ),
                      if (estudiante.informativos > 0)
                        DocenteBadgePill(
                          label: '${estudiante.informativos} info',
                          color: const Color(0xFF2563EB),
                        ),
                      if (estudiante.noAcusados > 0)
                        DocenteBadgePill(
                          label: '${estudiante.noAcusados} sin leer',
                          color: const Color(0xFF7C3AED),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: avatarColor.withValues(alpha: p.isDark ? 0.16 : 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chevron_right_rounded,
              color: avatarTextColor,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
