import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/libreta_escolar.dart';
import '../../../providers/estudiante_provider.dart';
import '../../../providers/notas_provider.dart';
import '../../../widgets/boletin_detalle_padre_view.dart';
import '../../../widgets/vista_libreta_escolar.dart';
import 'widgets/estudiante_module_ui.dart';

/// Notas y Boletín del estudiante — alineado 1:1 con `padre/notas_screen.dart`:
/// - Vista principal: Libreta Escolar Electrónica (`VistaLibretaEscolar`)
/// - Modo "Ver en detalle": selector de trimestre + `BoletinDetallePadreView`
///   con stats 2×2 y tarjetas desplegables por materia (`Todas` / `Por dimensión`).
class NotasScreen extends ConsumerStatefulWidget {
  const NotasScreen({super.key});

  @override
  ConsumerState<NotasScreen> createState() => _NotasScreenState();
}

class _NotasScreenState extends ConsumerState<NotasScreen> {
  bool _vistaDetalle = false;

  Future<void> _refrescar() async {
    if (!_vistaDetalle) {
      ref.invalidate(libretaEstudianteProvider);
      ref.invalidate(estudiantePerfilProvider);
      return;
    }

    ref.invalidate(periodosEvaluacionProvider);
    ref.invalidate(boletinProvider);
    final periodoId = ref.read(periodoSeleccionadoProvider);
    if (periodoId != null) {
      ref.invalidate(notasPorMateriaTrimestreProvider(periodoId));
      ref.invalidate(boletinDetalleEstudianteProvider(periodoId));
      ref.invalidate(calificacionesDetalleEstudianteProvider(periodoId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final isDark = p.isDark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final primaryEnd =
        isDark ? AppColors.darkPrimaryVariant : AppColors.lightPrimaryVariant;
    final onPrimary = isDark ? const Color(0xFF07162A) : Colors.white;
    final accentIcon = isDark ? p.accent : p.accentDark;

    final perfil = ref.watch(estudiantePerfilProvider).valueOrNull;
    final libreta = ref.watch(libretaEstudianteProvider).valueOrNull;
    final esInicial = (perfil?.nivelAcademico?.toLowerCase().contains('inicial') ??
            false) ||
        (libreta?.esInicial ?? false);

    final gradoInfo = [
      if (perfil?.gradoNombre != null &&
          perfil!.gradoNombre!.trim().isNotEmpty)
        perfil.gradoNombre!.trim(),
      if (perfil?.paraleloNombre != null &&
          perfil!.paraleloNombre!.trim().isNotEmpty)
        '"${perfil.paraleloNombre!.trim()}"',
    ].join(' ');

    final promedioHeader = libreta?.resumen.promedioActual;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PadreModuleTopBar(
                titulo: 'Notas y Boletín',
                subtitulo: _vistaDetalle ? 'Vista detallada' : 'Libreta Escolar',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: _refrescar,
                  ),
                ],
              ),
              // ── Cabecera compacta del estudiante + toggle segmentado ──
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                perfil?.nombreCompleto.trim().isNotEmpty == true
                                    ? perfil!.nombreCompleto.trim()
                                    : (libreta?.nombreCompleto.trim().isNotEmpty ==
                                            true
                                        ? libreta!.nombreCompleto.trim()
                                        : 'Mis Calificaciones'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: p.titleColor,
                                ),
                              ),
                              if (gradoInfo.isNotEmpty)
                                Text(
                                  _vistaDetalle
                                      ? '$gradoInfo · Vista Detallada'
                                      : gradoInfo,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.subtitleColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (esInicial)
                          _HeaderBadge(
                            icon: Icons.child_care_rounded,
                            label: 'Cualitativa',
                            color: primary,
                            isDark: isDark,
                          )
                        else if (promedioHeader != null)
                          _HeaderBadge(
                            icon: Icons.bar_chart_rounded,
                            label: 'Prom. ${formatNota(promedioHeader)}',
                            color: primary,
                            isDark: isDark,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.06)
                            : Colors.black.withValues(alpha: 0.05),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _ModeTab(
                              icon: Icons.auto_stories_rounded,
                              label: 'Libreta Escolar',
                              activo: !_vistaDetalle,
                              primary: primary,
                              primaryEnd: primaryEnd,
                              onPrimary: onPrimary,
                              onTap: () =>
                                  setState(() => _vistaDetalle = false),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: _ModeTab(
                              icon: Icons.insights_rounded,
                              label: 'Ver en detalle',
                              activo: _vistaDetalle,
                              primary: primary,
                              primaryEnd: primaryEnd,
                              onPrimary: onPrimary,
                              onTap: () =>
                                  setState(() => _vistaDetalle = true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: !_vistaDetalle
                    ? _LibretaEstudianteTab(
                        onVerDetalle: () =>
                            setState(() => _vistaDetalle = true),
                        onRefresh: _refrescar,
                      )
                    : _DetalleEstudianteTab(
                        matriculaId: perfil?.matriculaId ?? 0,
                        onRefresh: _refrescar,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibretaEstudianteTab extends ConsumerWidget {
  const _LibretaEstudianteTab({
    required this.onVerDetalle,
    required this.onRefresh,
  });

  final VoidCallback onVerDetalle;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final libretaAsync = ref.watch(libretaEstudianteProvider);

    return RefreshIndicator(
      color: p.accent,
      onRefresh: onRefresh,
      child: libretaAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
        error: (e, _) => EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudo cargar la Libreta Escolar.\n$e',
          onRetry: () => ref.invalidate(libretaEstudianteProvider),
        ),
        data: (libreta) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            VistaLibretaEscolar(
              libreta: libreta,
              onVerDetalle: onVerDetalle,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetalleEstudianteTab extends ConsumerWidget {
  const _DetalleEstudianteTab({
    required this.matriculaId,
    required this.onRefresh,
  });

  final int matriculaId;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final periodosAsync = ref.watch(periodosEvaluacionProvider);
    final periodoSeleccionado = ref.watch(periodoSeleccionadoProvider);

    return periodosAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => RefreshIndicator(
        color: p.accent,
        onRefresh: onRefresh,
        child: EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudieron cargar los trimestres.\n$e',
          onRetry: () => ref.invalidate(periodosEvaluacionProvider),
        ),
      ),
      data: (periodos) {
        if (periodos.isEmpty) {
          return RefreshIndicator(
            color: p.accent,
            onRefresh: onRefresh,
            child: const EstudiantePullToRefreshState(
              icon: Icons.calendar_today_outlined,
              mensaje: 'Todavía no hay trimestres configurados.',
            ),
          );
        }

        final ordenados = [...periodos]
          ..sort((a, b) => a.orden.compareTo(b.orden));
        final activoId = ordenados.any((per) => per.id == periodoSeleccionado)
            ? periodoSeleccionado!
            : ordenados.first.id;

        if (periodoSeleccionado != activoId) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref.read(periodoSeleccionadoProvider.notifier).state = activoId;
          });
        }

        return Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                itemCount: ordenados.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final periodo = ordenados[i];
                  final activo = periodo.id == activoId;
                  return PadreFilterPill(
                    label: periodo.nombre,
                    selected: activo,
                    onTap: () => ref
                        .read(periodoSeleccionadoProvider.notifier)
                        .state = periodo.id,
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                color: p.accent,
                onRefresh: onRefresh,
                child: _BoletinDetalleEstudiante(
                  matriculaId: matriculaId,
                  periodoEvaluacionId: activoId,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BoletinDetalleEstudiante extends ConsumerWidget {
  const _BoletinDetalleEstudiante({
    required this.matriculaId,
    required this.periodoEvaluacionId,
  });

  final int matriculaId;
  final int periodoEvaluacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final boletinAsync =
        ref.watch(boletinDetalleEstudianteProvider(periodoEvaluacionId));
    final califsAsync =
        ref.watch(calificacionesDetalleEstudianteProvider(periodoEvaluacionId));

    return boletinAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => EstudiantePullToRefreshState(
        icon: Icons.cloud_off_rounded,
        mensaje: 'Error al cargar las notas.\n$e',
        onRetry: () {
          ref.invalidate(notasPorMateriaTrimestreProvider(periodoEvaluacionId));
          ref.invalidate(boletinDetalleEstudianteProvider(periodoEvaluacionId));
          ref.invalidate(
            calificacionesDetalleEstudianteProvider(periodoEvaluacionId),
          );
        },
      ),
      data: (boletin) => BoletinDetallePadreView(
        boletin: boletin,
        matriculaId: matriculaId,
        periodoEvaluacionId: periodoEvaluacionId,
        evaluacionesOverride: califsAsync,
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.activo,
    required this.primary,
    required this.primaryEnd,
    required this.onPrimary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool activo;
  final Color primary;
  final Color primaryEnd;
  final Color onPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient:
            activo ? LinearGradient(colors: [primary, primaryEnd]) : null,
        boxShadow: activo
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: activo ? onPrimary : muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: activo ? onPrimary : muted,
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
