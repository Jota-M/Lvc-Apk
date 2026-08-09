import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/asistencia.dart';
import '../../../providers/asistencia_provider.dart';

Color _colorPorPorcentaje(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class AsistenciaScreen extends StatelessWidget {
  const AsistenciaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mi Asistencia'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Resumen'),
              Tab(text: 'Detalle diario'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ResumenTab(),
            _DetalleTab(),
          ],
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
    final resumenAsync = ref.watch(asistenciaResumenProvider);

    return resumenAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar asistencia: $e')),
      data: (materias) {
        if (materias.isEmpty) {
          return const Center(child: Text('Todavía no hay registros de asistencia.'));
        }

        final promedioGeneral =
            materias.map((m) => m.porcentajeAsistencia).reduce((a, b) => a + b) / materias.length;
        final criticas = materias.where((m) => m.porcentajeAsistencia < 70).length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ResumenGeneralCard(promedio: promedioGeneral, criticas: criticas, total: materias.length),
            const SizedBox(height: 16),
            ...materias.map((m) => _MateriaAsistenciaCard(item: m)),
          ],
        );
      },
    );
  }
}

class _ResumenGeneralCard extends StatelessWidget {
  const _ResumenGeneralCard({required this.promedio, required this.criticas, required this.total});
  final double promedio;
  final int criticas;
  final int total;

  @override
  Widget build(BuildContext context) {
    final color = _colorPorPorcentaje(promedio);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          _AnilloPorcentaje(porcentaje: promedio, color: color, size: 64),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Asistencia general', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  '$total materia${total == 1 ? '' : 's'} registrada${total == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                if (criticas > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 15, color: Color(0xFFEF4444)),
                      const SizedBox(width: 4),
                      Text(
                        '$criticas con asistencia crítica (<70%)',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFEF4444)),
                      ),
                    ],
                  ),
                ],
              ],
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = _colorPorPorcentaje(item.porcentajeAsistencia);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.1 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AnilloPorcentaje(porcentaje: item.porcentajeAsistencia, color: color, size: 56),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 2),
                Text(
                  '${item.totalClases} clase${item.totalClases == 1 ? '' : 's'} registrada${item.totalClases == 1 ? '' : 's'}',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.presentes > 0) _MiniChip('Presente', item.presentes, const Color(0xFF16A34A)),
                    if (item.ausentes > 0) _MiniChip('Ausente', item.ausentes, const Color(0xFFDC2626)),
                    if (item.tardanzas > 0) _MiniChip('Tardanza', item.tardanzas, const Color(0xFFD97706)),
                    if (item.justificados > 0) _MiniChip('Justif.', item.justificados, const Color(0xFF2563EB)),
                    if (item.faltasParciales > 0) _MiniChip('F. parcial', item.faltasParciales, const Color(0xFF7C3AED)),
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
  const _MiniChip(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label $count',
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }
}

class _AnilloPorcentaje extends StatelessWidget {
  const _AnilloPorcentaje({required this.porcentaje, required this.color, required this.size});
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
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: size * 0.22, color: color),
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
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progreso.clamp(0, 1), false, progressPaint);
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
    final detalleAsync = ref.watch(asistenciaDetalleProvider);

    return detalleAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar el historial: $e')),
      data: (registros) {
        if (registros.isEmpty) {
          return const Center(child: Text('No hay registros de asistencia todavía.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: registros.length,
          itemBuilder: (context, i) => _DetalleItem(item: registros[i]),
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
    final theme = Theme.of(context);
    final info = EstadoAsistenciaInfo.of(item.estado);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 44,
            decoration: BoxDecoration(color: info.color, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  _formatFecha(item.fecha) + (item.horaMarcacion != null ? ' · ${item.horaMarcacion}' : ''),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500),
                ),
                if (item.permisoCodigo != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Permiso ${item.permisoCodigo}${item.permisoMotivo != null ? ' · ${item.permisoMotivo}' : ''}',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500, fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: info.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              info.label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: info.color),
            ),
          ),
        ],
      ),
    );
  }
}