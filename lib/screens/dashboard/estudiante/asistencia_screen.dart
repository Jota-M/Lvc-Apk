import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/asistencia.dart';
import '../../../providers/asistencia_provider.dart';
import 'widgets/estudiante_module_ui.dart';

Color _colorPorPorcentaje(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class AsistenciaScreen extends StatelessWidget {
  const AsistenciaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                const PadreModuleTopBar(
                  titulo: 'Mi Asistencia',
                  subtitulo: 'Resumen y registro diario',
                  trailingIcon: Icons.fact_check_rounded,
                ),
                EstudianteSegmentedTabBar(
                  tabs: [
                    estudianteSegmentedTab(
                      icon: Icons.pie_chart_rounded,
                      label: 'Resumen',
                    ),
                    estudianteSegmentedTab(
                      icon: Icons.history_rounded,
                      label: 'Detalle diario',
                    ),
                  ],
                ),
                const Expanded(
                  child: TabBarView(
                    children: [
                      _ResumenTab(),
                      _DetalleTab(),
                    ],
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

// ─────────────────────────────────────────────────────────────
// RESUMEN — % de asistencia por materia
// ─────────────────────────────────────────────────────────────

class _ResumenTab extends ConsumerWidget {
  const _ResumenTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final resumenAsync = ref.watch(asistenciaResumenProvider);

    return resumenAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => RefreshIndicator(
        color: p.accent,
        onRefresh: () async => ref.invalidate(asistenciaResumenProvider),
        child: EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudo cargar la asistencia.\n$e',
          onRetry: () => ref.invalidate(asistenciaResumenProvider),
        ),
      ),
      data: (materias) {
        if (materias.isEmpty) {
          return RefreshIndicator(
            color: p.accent,
            onRefresh: () async => ref.invalidate(asistenciaResumenProvider),
            child: const EstudiantePullToRefreshState(
              icon: Icons.event_note_rounded,
              mensaje: 'Todavía no hay registros de asistencia.',
            ),
          );
        }

        final promedioGeneral =
            materias.map((m) => m.porcentajeAsistencia).reduce((a, b) => a + b) /
                materias.length;
        final criticas =
            materias.where((m) => m.porcentajeAsistencia < 70).length;
        final totalClases =
            materias.fold<int>(0, (sum, m) => sum + m.totalClases);
        final totalPresentes =
            materias.fold<int>(0, (sum, m) => sum + m.presentes);
        final totalAusentes =
            materias.fold<int>(0, (sum, m) => sum + m.ausentes);
        final totalTardanzas =
            materias.fold<int>(0, (sum, m) => sum + m.tardanzas);
        final totalJustificados =
            materias.fold<int>(0, (sum, m) => sum + m.justificados);

        return RefreshIndicator(
          color: p.accent,
          onRefresh: () async => ref.invalidate(asistenciaResumenProvider),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              _ResumenGeneralCard(
                promedio: promedioGeneral,
                criticas: criticas,
                totalMaterias: materias.length,
                totalClases: totalClases,
                presentes: totalPresentes,
                ausentes: totalAusentes,
                tardanzas: totalTardanzas,
                justificados: totalJustificados,
              ),
              const SizedBox(height: 18),
              EstudianteSectionHeader(
                icon: Icons.menu_book_rounded,
                titulo: 'Detalle por materia',
                countLabel:
                    '${materias.length} ${materias.length == 1 ? 'materia' : 'materias'}',
              ),
              const SizedBox(height: 12),
              ...materias.map((m) => _MateriaAsistenciaCard(item: m)),
            ],
          ),
        );
      },
    );
  }
}

class _ResumenGeneralCard extends StatelessWidget {
  const _ResumenGeneralCard({
    required this.promedio,
    required this.criticas,
    required this.totalMaterias,
    required this.totalClases,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
  });

  final double promedio;
  final int criticas;
  final int totalMaterias;
  final int totalClases;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorPorPorcentaje(promedio);
    final dividerColor = p.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : const Color(0xFFE3ECF5);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.30 : 0.26),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.42)
                : color.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _AnilloPorcentaje(porcentaje: promedio, color: color, size: 72),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Asistencia general',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: p.titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$totalMaterias materia${totalMaterias == 1 ? '' : 's'} · $totalClases clase${totalClases == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                    if (criticas > 0) ...[
                      const SizedBox(height: 8),
                      EstudianteBadgePill(
                        label: '$criticas con asistencia crítica (<70%)',
                        icon: Icons.warning_amber_rounded,
                        color: const Color(0xFFEF4444),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(height: 1, color: dividerColor),
          const SizedBox(height: 12),
          Row(
            children: [
              _StatCell(
                label: 'Presentes',
                value: presentes,
                color: const Color(0xFF16A34A),
              ),
              _StatCell(
                label: 'Ausentes',
                value: ausentes,
                color: const Color(0xFFDC2626),
              ),
              _StatCell(
                label: 'Tardanzas',
                value: tardanzas,
                color: const Color(0xFFD97706),
              ),
              _StatCell(
                label: 'Justif.',
                value: justificados,
                color: const Color(0xFF2563EB),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w900,
              color: color,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MateriaAsistenciaCard extends StatelessWidget {
  const _MateriaAsistenciaCard({required this.item});
  final ReporteAsistenciaMateria item;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorPorPorcentaje(item.porcentajeAsistencia);
    final dividerColor = p.isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFDCE8F3);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.22 : 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : p.accent.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _AnilloPorcentaje(
            porcentaje: item.porcentajeAsistencia,
            color: color,
            size: 54,
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 42, color: dividerColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.materiaNombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: p.titleColor,
                    letterSpacing: -0.2,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item.totalClases} clase${item.totalClases == 1 ? '' : 's'} registrada${item.totalClases == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.subtitleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.presentes > 0)
                      EstudianteBadgePill(
                        label: 'Presente ${item.presentes}',
                        color: const Color(0xFF16A34A),
                      ),
                    if (item.ausentes > 0)
                      EstudianteBadgePill(
                        label: 'Ausente ${item.ausentes}',
                        color: const Color(0xFFDC2626),
                      ),
                    if (item.tardanzas > 0)
                      EstudianteBadgePill(
                        label: 'Tardanza ${item.tardanzas}',
                        color: const Color(0xFFD97706),
                      ),
                    if (item.justificados > 0)
                      EstudianteBadgePill(
                        label: 'Justif. ${item.justificados}',
                        color: const Color(0xFF2563EB),
                      ),
                    if (item.faltasParciales > 0)
                      EstudianteBadgePill(
                        label: 'F. parcial ${item.faltasParciales}',
                        color: const Color(0xFF7C3AED),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnilloPorcentaje extends StatelessWidget {
  const _AnilloPorcentaje({
    required this.porcentaje,
    required this.color,
    required this.size,
  });

  final double porcentaje;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _AnilloPainter(progreso: porcentaje / 100, color: color),
          ),
          Text(
            '${porcentaje.toStringAsFixed(0)}%',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: size * 0.22,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnilloPainter extends CustomPainter {
  _AnilloPainter({required this.progreso, required this.color});
  final double progreso;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.09;
    final center = size.center(Offset.zero);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progreso.clamp(0, 1),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AnilloPainter oldDelegate) =>
      oldDelegate.progreso != progreso || oldDelegate.color != color;
}

// ─────────────────────────────────────────────────────────────
// DETALLE — historial diario
// ─────────────────────────────────────────────────────────────

class _DetalleTab extends ConsumerWidget {
  const _DetalleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final detalleAsync = ref.watch(asistenciaDetalleProvider);

    return detalleAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => RefreshIndicator(
        color: p.accent,
        onRefresh: () async => ref.invalidate(asistenciaDetalleProvider),
        child: EstudiantePullToRefreshState(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No se pudo cargar el historial.\n$e',
          onRetry: () => ref.invalidate(asistenciaDetalleProvider),
        ),
      ),
      data: (registros) {
        if (registros.isEmpty) {
          return RefreshIndicator(
            color: p.accent,
            onRefresh: () async => ref.invalidate(asistenciaDetalleProvider),
            child: const EstudiantePullToRefreshState(
              icon: Icons.history_rounded,
              mensaje: 'No hay registros de asistencia todavía.',
            ),
          );
        }
        return RefreshIndicator(
          color: p.accent,
          onRefresh: () async => ref.invalidate(asistenciaDetalleProvider),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            itemCount: registros.length,
            itemBuilder: (context, i) => _DetalleItem(item: registros[i]),
          ),
        );
      },
    );
  }
}

class _DetalleItem extends StatelessWidget {
  const _DetalleItem({required this.item});
  final AsistenciaDetalleItem item;

  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  String _formatFecha(String fecha) {
    try {
      final date = DateTime.parse(fecha);
      final dia = _dias[date.weekday - 1];
      final mes = _meses[date.month - 1];
      return '$dia ${date.day} $mes';
    } catch (_) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final info = EstadoAsistenciaInfo.of(item.estado);

    return EstudianteSurfaceCard(
      accentOverride: info.color,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      child: Row(
        children: [
          Container(
            width: 5,
            height: 44,
            decoration: BoxDecoration(
              color: info.color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.materiaNombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: p.titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatFecha(item.fecha) +
                      (item.horaMarcacion != null
                          ? ' · ${item.horaMarcacion}'
                          : ''),
                  style: TextStyle(
                    fontSize: 11.8,
                    color: p.subtitleColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (item.permisoCodigo != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Permiso ${item.permisoCodigo}${item.permisoMotivo != null ? ' · ${item.permisoMotivo}' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.2,
                      color: p.subtitleColor,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          EstudianteBadgePill(label: info.label, color: info.color),
        ],
      ),
    );
  }
}
