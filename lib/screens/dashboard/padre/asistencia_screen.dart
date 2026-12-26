import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/hijo.dart';
import '../../../models/padre_asistencia.dart';
import '../../../providers/padre_asistencia_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'solicitar_permiso_screen.dart';

Color _colorPorPorcentaje(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

IconData _iconoPorEstado(String? estado) {
  switch (estado) {
    case 'presente':
      return Icons.check_circle_rounded;
    case 'ausente':
      return Icons.cancel_rounded;
    case 'tardanza':
      return Icons.schedule_rounded;
    case 'justificado':
      return Icons.verified_rounded;
    case 'falta_parcial':
      return Icons.remove_circle_outline_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}

/// Asistencia de un hijo puntual — diseño unificado con el selector de hijos
/// (fondo sutil con olas, barra superior minimalista, tabs en píldora y cards
/// limpias adaptadas a modo claro y oscuro).
class AsistenciaScreen extends StatelessWidget {
  const AsistenciaScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final gradoParalelo = [hijo.grado, hijo.paralelo]
        .where((e) => e != null && e.trim().isNotEmpty)
        .join(' - ');
    final subtitulo = [hijo.nombreCorto, if (gradoParalelo.isNotEmpty) gradoParalelo]
        .join(' · ');

    if (hijo.matriculaId == null) {
      return Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                PadreModuleTopBar(
                  titulo: 'Asistencia',
                  subtitulo: subtitulo,
                  trailingIcon: Icons.event_available_rounded,
                ),
                const Expanded(
                  child: SelectorHijosStateCard(
                    icon: Icons.event_busy_outlined,
                    mensaje:
                        'Tu hijo no tiene una matrícula activa en el período actual.',
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                PadreModuleTopBar(
                  titulo: 'Asistencia',
                  subtitulo: subtitulo,
                  trailingIcon: Icons.event_available_rounded,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: _SegmentedTabs(palette: p),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _ResumenTab(matriculaId: hijo.matriculaId!),
                      _HistorialTab(matriculaId: hijo.matriculaId!),
                      _PermisosTab(hijo: hijo),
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

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({required this.palette});
  final SelectorHijosPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : p.accent.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        splashBorderRadius: BorderRadius.circular(12),
        indicator: BoxDecoration(
          color: p.accent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: p.isDark ? 0.25 : 0.28),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        labelColor: p.isDark ? Colors.black : Colors.white,
        unselectedLabelColor: p.subtitleColor,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.1,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        tabs: const [
          Tab(height: 38, text: 'Resumen'),
          Tab(height: 38, text: 'Historial'),
          Tab(height: 38, text: 'Permisos'),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// RESUMEN
// ─────────────────────────────────────────────────────────────

class _ResumenTab extends ConsumerWidget {
  const _ResumenTab({required this.matriculaId});
  final int matriculaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final resumenAsync = ref.watch(resumenAsistenciaHijoProvider(matriculaId));

    return resumenAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: p.accent)),
      error: (e, _) => SelectorHijosStateCard(
        icon: Icons.cloud_off_rounded,
        mensaje: 'No pudimos cargar el resumen de asistencia.',
        onRetry: () => ref.invalidate(resumenAsistenciaHijoProvider(matriculaId)),
      ),
      data: (resumen) {
        if (resumen.porMateria.isEmpty) {
          return const SelectorHijosStateCard(
            icon: Icons.event_note_rounded,
            mensaje: 'Todavía no hay registros de asistencia.',
          );
        }
        final criticas = resumen.porMateria
            .where((m) => m.porcentajeAsistencia < 70)
            .length;
        final totalMaterias = resumen.porMateria.length;

        return RefreshIndicator(
          color: p.accent,
          onRefresh: () async =>
              ref.invalidate(resumenAsistenciaHijoProvider(matriculaId)),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              _ResumenGeneralCard(
                resumen: resumen,
                criticas: criticas,
                totalMaterias: totalMaterias,
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 19,
                      color: p.titleColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Detalle por materia',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: p.titleColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: p.isDark ? 0.16 : 0.13),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: p.accent.withValues(alpha: p.isDark ? 0.28 : 0.20),
                        ),
                      ),
                      child: Text(
                        '$totalMaterias materia${totalMaterias == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: p.isDark ? p.accent : p.accentDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...resumen.porMateria.map((m) => _MateriaAsistenciaCard(item: m)),
            ],
          ),
        );
      },
    );
  }
}

class _ResumenGeneralCard extends StatelessWidget {
  const _ResumenGeneralCard({
    required this.resumen,
    required this.criticas,
    required this.totalMaterias,
  });
  final ResumenAsistenciaHijo resumen;
  final int criticas;
  final int totalMaterias;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorPorPorcentaje(resumen.porcentajeGlobal);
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
              _AnilloPorcentaje(
                porcentaje: resumen.porcentajeGlobal,
                color: color,
                size: 74,
              ),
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
                      '$totalMaterias materia${totalMaterias == 1 ? '' : 's'} · ${resumen.totalClases} clases',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                    if (criticas > 0) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(
                            alpha: p.isDark ? 0.18 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFEF4444).withValues(
                              alpha: 0.28,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 14,
                              color: Color(0xFFEF4444),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                '$criticas con asistencia crítica (<70%)',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            ),
                          ],
                        ),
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
                value: resumen.totalPresentes,
                color: const Color(0xFF16A34A),
              ),
              _StatCell(
                label: 'Ausentes',
                value: resumen.totalAusentes,
                color: const Color(0xFFDC2626),
              ),
              _StatCell(
                label: 'Tardanzas',
                value: resumen.totalTardanzas,
                color: const Color(0xFFD97706),
              ),
              _StatCell(
                label: 'Justif.',
                value: resumen.totalJustificados,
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
  final ResumenPorMateria item;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = _colorPorPorcentaje(item.porcentajeAsistencia);
    final dividerColor = p.isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFDCE8F3);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
                      _MiniChip(
                        'Presente ${item.presentes}',
                        const Color(0xFF16A34A),
                      ),
                    if (item.ausentes > 0)
                      _MiniChip(
                        'Ausente ${item.ausentes}',
                        const Color(0xFFDC2626),
                      ),
                    if (item.tardanzas > 0)
                      _MiniChip(
                        'Tardanza ${item.tardanzas}',
                        const Color(0xFFD97706),
                      ),
                    if (item.justificados > 0)
                      _MiniChip(
                        'Justif. ${item.justificados}',
                        const Color(0xFF2563EB),
                      ),
                    if (item.faltasParciales > 0)
                      _MiniChip(
                        'F. parcial ${item.faltasParciales}',
                        const Color(0xFF7C3AED),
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

class _MiniChip extends StatelessWidget {
  const _MiniChip(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5.5,
            height: 5.5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: color,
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
          Container(
            width: size - 6,
            height: size - 6,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
          ),
          CustomPaint(
            size: Size(size, size),
            painter: _AnilloPainter(progreso: porcentaje / 100, color: color),
          ),
          Text(
            '${porcentaje.toStringAsFixed(0)}%',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: size * 0.23,
              color: color,
              letterSpacing: -0.5,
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
    final strokeWidth = size.width * 0.095;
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
// HISTORIAL
// ─────────────────────────────────────────────────────────────

class _HistorialTab extends ConsumerWidget {
  const _HistorialTab({required this.matriculaId});
  final int matriculaId;

  static const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  String _formatFecha(String fecha) {
    try {
      final date = DateTime.parse(fecha);
      return '${_dias[date.weekday - 1]} ${date.day} ${_meses[date.month - 1]}';
    } catch (_) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final historialAsync = ref.watch(historialAsistenciaHijoProvider(matriculaId));
    final filtros = ref.watch(filtrosHistorialHijoProvider(matriculaId));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FiltroChip(
                  label: 'Todos',
                  activo: filtros.estado == null,
                  onTap: () => ref
                      .read(filtrosHistorialHijoProvider(matriculaId).notifier)
                      .state = filtros.copyWith(limpiarEstado: true, page: 1),
                ),
                for (final e in const [
                  'ausente',
                  'tardanza',
                  'justificado',
                  'falta_parcial',
                ])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _FiltroChip(
                      label: EstadoAsistenciaInfo.of(e).label,
                      activo: filtros.estado == e,
                      onTap: () => ref
                          .read(filtrosHistorialHijoProvider(matriculaId).notifier)
                          .state = filtros.copyWith(estado: e, page: 1),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: historialAsync.when(
            loading: () =>
                Center(child: CircularProgressIndicator(color: p.accent)),
            error: (_, _) => SelectorHijosStateCard(
              icon: Icons.cloud_off_rounded,
              mensaje: 'No pudimos cargar el historial de asistencia.',
              onRetry: () =>
                  ref.invalidate(historialAsistenciaHijoProvider(matriculaId)),
            ),
            data: (resp) {
              if (resp.asistencias.isEmpty) {
                return const SelectorHijosStateCard(
                  icon: Icons.history_rounded,
                  mensaje: 'No hay registros de asistencia todavía.',
                );
              }
              return RefreshIndicator(
                color: p.accent,
                onRefresh: () async => ref.invalidate(
                  historialAsistenciaHijoProvider(matriculaId),
                ),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  itemCount: resp.asistencias.length +
                      (resp.paginacion.totalPages > filtros.page ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= resp.asistencias.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: () => ref
                                .read(
                                  filtrosHistorialHijoProvider(matriculaId)
                                      .notifier,
                                )
                                .state = filtros.copyWith(page: filtros.page + 1),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: p.cardBg,
                              side: BorderSide(
                                color: p.accent.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Cargar más',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: p.isDark ? p.accent : p.accentDark,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    return _DetalleItem(
                      item: resp.asistencias[i],
                      formatFecha: _formatFecha,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({
    required this.label,
    required this.activo,
    required this.onTap,
  });
  final String label;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Material(
      color: activo ? p.accent : p.cardBg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: activo
                  ? p.accent
                  : p.accent.withValues(alpha: p.isDark ? 0.22 : 0.16),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: activo ? FontWeight.w800 : FontWeight.w600,
              color: activo
                  ? (p.isDark ? Colors.black : Colors.white)
                  : p.subtitleColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetalleItem extends StatelessWidget {
  const _DetalleItem({required this.item, required this.formatFecha});
  final AsistenciaHijoItem item;
  final String Function(String) formatFecha;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final info = EstadoAsistenciaInfo.of(item.estado);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: info.color.withValues(alpha: p.isDark ? 0.22 : 0.14),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : p.accent.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: p.isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconoPorEstado(item.estado),
                  color: info.color,
                  size: 21,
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
                        fontSize: 13.5,
                        color: p.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 11.5,
                          color: p.subtitleColor,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            formatFecha(item.fecha) +
                                (item.horaMarcacion != null
                                    ? ' · ${item.horaMarcacion}'
                                    : ''),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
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
              const SizedBox(width: 8),
              HijoEstadoBadge(label: info.label, color: info.color, conPunto: true),
            ],
          ),
          if (item.tienePermiso && item.permisoCodigo != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 3.5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(
                  alpha: p.isDark ? 0.18 : 0.10,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    size: 12,
                    color: Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Permiso ${item.permisoCodigo}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// PERMISOS
// ─────────────────────────────────────────────────────────────

class _PermisosTab extends ConsumerWidget {
  const _PermisosTab({required this.hijo});
  final Hijo hijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final permisosAsync = ref.watch(permisosHijoProvider(hijo.estudianteId));
    final estadoFiltro = ref.watch(
      filtroEstadoPermisosHijoProvider(hijo.estudianteId),
    );
    final List<ResumenPorMateria> materiasCargadas = hijo.matriculaId != null
        ? (ref
                .watch(resumenAsistenciaHijoProvider(hijo.matriculaId!))
                .valueOrNull
                ?.porMateria ??
            const [])
        : const [];

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.isDark ? Colors.black : Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () async {
          final materias = <(int, String)>[
            for (final m in materiasCargadas) (m.asignacionId, m.materiaNombre),
          ];
          final creado = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => SolicitarPermisoScreen(
                hijo: hijo,
                materiasDisponibles: materias,
              ),
            ),
          );
          if (creado == true) {
            ref.invalidate(permisosHijoProvider(hijo.estudianteId));
          }
        },
        icon: const Icon(Icons.note_add_outlined),
        label: const Text(
          'Solicitar permiso',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FiltroChip(
                    label: 'Todos',
                    activo: estadoFiltro == null,
                    onTap: () => ref
                        .read(
                          filtroEstadoPermisosHijoProvider(hijo.estudianteId)
                              .notifier,
                        )
                        .state = null,
                  ),
                  for (final e in const [
                    'pendiente',
                    'aprobada',
                    'rechazada',
                    'cancelada',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _FiltroChip(
                        label: EstadoPermisoInfo.of(e).label,
                        activo: estadoFiltro == e,
                        onTap: () => ref
                            .read(
                              filtroEstadoPermisosHijoProvider(
                                hijo.estudianteId,
                              ).notifier,
                            )
                            .state = e,
                      ),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: permisosAsync.when(
              loading: () =>
                  Center(child: CircularProgressIndicator(color: p.accent)),
              error: (_, _) => SelectorHijosStateCard(
                icon: Icons.cloud_off_rounded,
                mensaje: 'No pudimos cargar los permisos.',
                onRetry: () =>
                    ref.invalidate(permisosHijoProvider(hijo.estudianteId)),
              ),
              data: (resp) {
                if (resp.solicitudes.isEmpty) {
                  return const SelectorHijosStateCard(
                    icon: Icons.mark_email_read_outlined,
                    mensaje:
                        'Todavía no solicitaste ningún permiso para este hijo.',
                  );
                }
                return RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async =>
                      ref.invalidate(permisosHijoProvider(hijo.estudianteId)),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                    itemCount: resp.solicitudes.length,
                    itemBuilder: (context, i) => _PermisoCard(
                      solicitud: resp.solicitudes[i],
                      estudianteId: hijo.estudianteId,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PermisoCard extends ConsumerWidget {
  const _PermisoCard({required this.solicitud, required this.estudianteId});
  final SolicitudPermisoHijo solicitud;
  final int estudianteId;

  String _formatFecha(String fecha) {
    try {
      final d = DateTime.parse(fecha);
      const meses = [
        'ene', 'feb', 'mar', 'abr', 'may', 'jun',
        'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
      ];
      return '${d.day} ${meses[d.month - 1]} ${d.year}';
    } catch (_) {
      return fecha;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final info = EstadoPermisoInfo.of(solicitud.estado);
    final motivo = MotivoPermiso.porValue(solicitud.motivo);
    final enviando = ref.watch(permisoActionsProvider);

    final detalleFecha = _formatFecha(solicitud.fechaAusencia) +
        (solicitud.esDiaCompleto
            ? ' · Día completo'
            : ' · ${solicitud.horaInicio ?? ''} – ${solicitud.horaFin ?? ''}') +
        (solicitud.materiaNombre != null
            ? ' · ${solicitud.materiaNombre}'
            : '');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: info.color.withValues(alpha: p.isDark ? 0.24 : 0.16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: p.isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Text(
                  motivo?.icono ?? '📝',
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      motivo?.label ?? solicitud.motivo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.titleColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detalleFecha,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              HijoEstadoBadge(
                label: info.label,
                color: info.color,
                conPunto: true,
              ),
            ],
          ),
          if (solicitud.descripcion != null &&
              solicitud.descripcion!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : const Color(0xFFF3F7FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                solicitud.descripcion!,
                style: TextStyle(fontSize: 12.5, color: p.subtitleColor),
              ),
            ),
          ],
          if (solicitud.estado == 'rechazada' &&
              solicitud.motivoRechazo != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(
                  alpha: p.isDark ? 0.16 : 0.08,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Motivo de rechazo: ${solicitud.motivoRechazo}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (solicitud.estado == 'pendiente') ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: enviando
                    ? null
                    : () async {
                        final confirmar = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Cancelar solicitud'),
                            content: const Text(
                              '¿Seguro que querés cancelar esta solicitud de permiso?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('No'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Sí, cancelar'),
                              ),
                            ],
                          ),
                        );
                        if (confirmar == true) {
                          await ref
                              .read(permisoActionsProvider.notifier)
                              .cancelar(
                                solicitud.id,
                                estudianteId: estudianteId,
                              );
                        }
                      },
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Cancelar solicitud'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFDC2626),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
