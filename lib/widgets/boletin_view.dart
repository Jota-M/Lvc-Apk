import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/boletin_item.dart';
import 'selector_hijos_layout.dart';

/// Vista del boletín de un trimestre (resumen + card por materia).
/// Alineada con el estilo visual Obsidian/Light de Padre y Docente.
const Map<String, Map<String, dynamic>> dimensionesNotas = {
  'SER': {'label': 'Ser', 'color': Color(0xFF10B981), 'pct': 10},
  'SAB': {'label': 'Saber', 'color': Color(0xFF3B82F6), 'pct': 40},
  'HAC': {'label': 'Hacer', 'color': Color(0xFFF59E0B), 'pct': 45},
  'AUT': {'label': 'Autoeval.', 'color': Color(0xFF8B5CF6), 'pct': 5},
};

Color colorPorNota(double? nota, bool isDark) {
  if (nota == null) {
    return isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  }
  if (nota >= 70) return const Color(0xFF10B981);
  if (nota >= 51) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class BoletinView extends StatelessWidget {
  const BoletinView({super.key, required this.boletin});

  final List<BoletinItem> boletin;

  @override
  Widget build(BuildContext context) {
    if (boletin.isEmpty) {
      return const SelectorHijosStateCard(
        icon: Icons.grade_outlined,
        mensaje: 'No hay notas registradas para este trimestre.',
      );
    }

    final aprobadas = boletin.where((b) => b.aprobado).length;
    final reprobadas =
        boletin.where((b) => !b.aprobado && b.notaFinal != null).length;
    final conNota = boletin.where((b) => b.notaFinal != null).toList();
    final promedio = conNota.isEmpty
        ? null
        : conNota.map((b) => b.notaFinal!).reduce((a, b) => a + b) /
            conNota.length;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        _ResumenStats(
          aprobadas: aprobadas,
          reprobadas: reprobadas,
          promedio: promedio,
        ),
        const SizedBox(height: 16),
        ...boletin.map((item) => _MateriaCard(item: item)),
      ],
    );
  }
}

class _ResumenStats extends StatelessWidget {
  const _ResumenStats({
    required this.aprobadas,
    required this.reprobadas,
    required this.promedio,
  });

  final int aprobadas;
  final int reprobadas;
  final double? promedio;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final stats = [
      (label: 'Aprobadas', value: '$aprobadas', color: const Color(0xFF10B981)),
      (
        label: 'Reprobadas',
        value: '$reprobadas',
        color: const Color(0xFFEF4444),
      ),
      (
        label: 'Promedio',
        value: promedio != null ? promedio!.toStringAsFixed(1) : '—',
        color: const Color(0xFF3B82F6),
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              decoration: BoxDecoration(
                color: p.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: stats[i].color.withValues(
                        alpha: p.isDark ? 0.28 : 0.20,
                      ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: p.isDark
                        ? Colors.black.withValues(alpha: 0.30)
                        : stats[i].color.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    stats[i].value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: stats[i].color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stats[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: p.subtitleColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.item});
  final BoletinItem item;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final color = colorPorNota(item.notaFinal, p.isDark);
    final estadoLabel = item.notaFinal == null
        ? 'Sin nota'
        : (item.aprobado ? 'Aprobado' : 'Reprobado');
    final pillTextColor = p.isDark
        ? Color.lerp(color, Colors.white, 0.28)!
        : Color.lerp(color, Colors.black, 0.18)!;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: p.isDark ? 0.25 : 0.16),
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.35)
                : color.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AnilloNota(nota: item.notaFinal, color: color),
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
                          item.materiaNombre,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: p.titleColor,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: p.isDark ? 0.18 : 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                color.withValues(alpha: p.isDark ? 0.32 : 0.22),
                          ),
                        ),
                        child: Text(
                          estadoLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: pillTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Mínimo aprobación: ${item.notaMinima.toStringAsFixed(0)} pts',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.subtitleColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _BarraDimension(codigo: 'SER', nota: item.notaSer),
                  _BarraDimension(codigo: 'SAB', nota: item.notaSaber),
                  _BarraDimension(codigo: 'HAC', nota: item.notaHacer),
                  _BarraDimension(codigo: 'AUT', nota: item.notaAuto),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anillo de progreso circular con la nota final en el centro.
class _AnilloNota extends StatelessWidget {
  const _AnilloNota({required this.nota, required this.color});
  final double? nota;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final valor = (nota ?? 0) / 100;
    return SizedBox(
      width: 66,
      height: 66,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(66, 66),
            painter: _AnilloPainter(progreso: valor, color: color),
          ),
          nota != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nota!.toStringAsFixed(1),
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15.5,
                        color: color,
                      ),
                    ),
                    Text(
                      '/100',
                      style: TextStyle(
                        fontSize: 8.5,
                        color: p.subtitleColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              : Icon(Icons.hourglass_empty_rounded, color: color, size: 22),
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
    const strokeWidth = 6.0;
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

class _BarraDimension extends StatelessWidget {
  const _BarraDimension({required this.codigo, required this.nota});
  final String codigo;
  final double? nota;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final cfg = dimensionesNotas[codigo]!;
    final Color color = cfg['color'] as Color;
    final double valor = nota ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                '${cfg['label']}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.subtitleColor,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${cfg['pct']}%',
                style: TextStyle(
                  fontSize: 10.5,
                  color: p.subtitleColor.withValues(alpha: 0.72),
                ),
              ),
              const Spacer(),
              Text(
                nota != null ? nota!.toStringAsFixed(1) : 'Sin datos',
                style: TextStyle(
                  fontSize: nota != null ? 12.5 : 10.5,
                  fontWeight: FontWeight.w900,
                  color: nota != null
                      ? color
                      : p.subtitleColor.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (valor / 100).clamp(0, 1),
              minHeight: 6,
              backgroundColor: color.withValues(alpha: p.isDark ? 0.16 : 0.10),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}
