import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/tarea.dart';
import '../../../providers/tareas_provider.dart';
import 'rendir_examen_screen.dart';
import 'tarea_detalle_sheet.dart';
import 'widgets/estudiante_module_ui.dart';

final _filtroEstadoProvider = StateProvider<EstadoTarea?>((ref) => null);

Color _colorEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return const Color(0xFF10B981);
    case EstadoTarea.atrasado:
      return const Color(0xFFEF4444);
    case EstadoTarea.ausente:
      return const Color(0xFF6B7280);
    case EstadoTarea.pendiente:
      return const Color(0xFFF59E0B);
  }
}

String _labelEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return 'Entregado';
    case EstadoTarea.atrasado:
      return 'Atrasado';
    case EstadoTarea.ausente:
      return 'Ausente';
    case EstadoTarea.pendiente:
      return 'Pendiente';
  }
}

String _labelPlural(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return 'Entregadas';
    case EstadoTarea.atrasado:
      return 'Atrasadas';
    case EstadoTarea.ausente:
      return 'Ausentes';
    case EstadoTarea.pendiente:
      return 'Pendientes';
  }
}

IconData _iconoEstado(EstadoTarea estado) {
  switch (estado) {
    case EstadoTarea.entregado:
      return Icons.check_circle_rounded;
    case EstadoTarea.atrasado:
      return Icons.warning_amber_rounded;
    case EstadoTarea.ausente:
      return Icons.person_off_rounded;
    case EstadoTarea.pendiente:
      return Icons.schedule_rounded;
  }
}

class TareasScreen extends ConsumerWidget {
  const TareasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;
    final tareasAsync = ref.watch(tareasProvider);
    final filtro = ref.watch(_filtroEstadoProvider);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis Tareas',
                subtitulo: 'Actividades y evaluaciones',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: () => ref.invalidate(tareasProvider),
                  ),
                ],
              ),
              Expanded(
                child: tareasAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => RefreshIndicator(
                    color: p.accent,
                    onRefresh: () async => ref.invalidate(tareasProvider),
                    child: EstudiantePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudieron cargar las tareas.\n$e',
                      onRetry: () => ref.invalidate(tareasProvider),
                    ),
                  ),
                  data: (data) {
                    if (data.tareas.isEmpty) {
                      return RefreshIndicator(
                        color: p.accent,
                        onRefresh: () async => ref.invalidate(tareasProvider),
                        child: const EstudiantePullToRefreshState(
                          icon: Icons.assignment_outlined,
                          mensaje: 'No hay tareas publicadas todavía.',
                        ),
                      );
                    }

                    final visibles = filtro == null
                        ? data.tareas
                        : data.tareas
                            .where((t) => t.estadoCalculado == filtro)
                            .toList();

                    return RefreshIndicator(
                      color: p.accent,
                      onRefresh: () async => ref.invalidate(tareasProvider),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _ResumenGrid(
                            resumen: data.resumen,
                            filtroActivo: filtro,
                            onTap: (estado) {
                              final notifier =
                                  ref.read(_filtroEstadoProvider.notifier);
                              notifier.state =
                                  filtro == estado ? null : estado;
                            },
                          ),
                          const SizedBox(height: 18),
                          EstudianteSectionHeader(
                            icon: Icons.assignment_rounded,
                            titulo: filtro == null
                                ? 'Todas las tareas'
                                : _labelPlural(filtro),
                            countLabel: '${visibles.length}',
                            trailing: filtro != null
                                ? TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      foregroundColor: accentIcon,
                                    ),
                                    onPressed: () => ref
                                        .read(_filtroEstadoProvider.notifier)
                                        .state = null,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                    ),
                                    label: const Text(
                                      'Ver todas',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 12),
                          if (visibles.isEmpty)
                            SelectorHijosStateCard(
                              icon: Icons.filter_list_off_rounded,
                              mensaje: 'No hay tareas en este estado.',
                            )
                          else
                            ...visibles.map((t) => _TareaCard(tarea: t)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumenGrid extends StatelessWidget {
  const _ResumenGrid({
    required this.resumen,
    required this.filtroActivo,
    required this.onTap,
  });

  final ResumenTareas resumen;
  final EstadoTarea? filtroActivo;
  final void Function(EstadoTarea) onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final stats = [
      (EstadoTarea.pendiente, resumen.pendientes),
      (EstadoTarea.atrasado, resumen.atrasados),
      (EstadoTarea.entregado, resumen.entregados),
      (EstadoTarea.ausente, resumen.ausentes),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.05,
      children: stats.map((s) {
        final (estado, valor) = s;
        final color = _colorEstado(estado);
        final seleccionado = filtroActivo == estado;
        final borderColor = color.withValues(
          alpha: seleccionado ? 0.72 : (p.isDark ? 0.25 : 0.18),
        );

        return Material(
          color: seleccionado
              ? Color.alphaBlend(
                  color.withValues(alpha: p.isDark ? 0.16 : 0.08),
                  p.cardBg,
                )
              : p.cardBg,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onTap(estado),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: borderColor,
                  width: seleccionado ? 1.8 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.isDark
                        ? Colors.black.withValues(alpha: 0.30)
                        : color.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  EstudianteIconBox(
                    icon: _iconoEstado(estado),
                    color: color,
                    size: 36,
                    iconSize: 19,
                    borderRadius: 11,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$valor',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            height: 1.05,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _labelPlural(estado),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TareaCard extends ConsumerWidget {
  const _TareaCard({required this.tarea});
  final TareaEstudiante tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorEstado(tarea.estadoCalculado);
    final iconColor = tarea.esVirtual ? p.accent : color;

    return EstudianteSurfaceCard(
      accentOverride: color,
      padding: const EdgeInsets.all(14),
      onTap: () async {
        final actualizado = await mostrarDetalleTarea(context, tarea);
        if (actualizado == true) {
          ref.invalidate(tareasProvider);
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              EstudianteIconBox(
                icon: tarea.esVirtual
                    ? Icons.quiz_rounded
                    : _iconoEstado(tarea.estadoCalculado),
                color: iconColor,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tarea.evaluacionNombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.titleColor,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tarea.materiaNombre} · ${tarea.dimensionNombre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        EstudianteBadgePill(
                          label: _labelEstado(tarea.estadoCalculado),
                          color: color,
                        ),
                        if (tarea.esVirtual)
                          EstudianteBadgePill(
                            label: 'En Línea',
                            icon: Icons.computer_rounded,
                            color: p.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (tarea.fechaLimite != null) ...[
                          Icon(
                            Icons.event_outlined,
                            size: 13.5,
                            color: p.subtitleColor,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              _fechaLimiteLabel(tarea),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: p.subtitleColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (tarea.puntajeObtenido != null) ...[
                          const Spacer(),
                          Text(
                            '${tarea.puntajeObtenido!.toStringAsFixed(1)}/${tarea.puntajeMaximo.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: color,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              EstudianteChevronCircle(color: color),
            ],
          ),
          if (tarea.esVirtual &&
              tarea.estadoCalculado != EstadoTarea.entregado) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context)
                      .push(
                    MaterialPageRoute(
                      builder: (_) => RendirExamenScreen(
                        evaluacionId: tarea.evaluacionId,
                        evaluacionNombre: tarea.evaluacionNombre,
                      ),
                    ),
                  )
                      .then((_) {
                    ref.invalidate(tareasProvider);
                  });
                },
                icon: const Icon(Icons.play_arrow_rounded, size: 19),
                label: const Text(
                  'Rendir Examen Virtual',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _fechaLimiteLabel(TareaEstudiante t) {
    final dias = t.diasRestantes;
    if (t.estadoCalculado == EstadoTarea.entregado) return 'Entregado';
    if (dias == null) return _fmtFecha(t.fechaLimite!);
    if (dias < 0) {
      return 'Venció hace ${dias.abs()} día${dias.abs() == 1 ? '' : 's'}';
    }
    if (dias == 0) return 'Vence hoy';
    if (dias == 1) return 'Vence mañana';
    return 'Vence en $dias días';
  }

  String _fmtFecha(String fecha) {
    try {
      final d = DateTime.parse(fecha);
      return '${d.day}/${d.month}/${d.year}';
    } catch (_) {
      return fecha;
    }
  }
}
