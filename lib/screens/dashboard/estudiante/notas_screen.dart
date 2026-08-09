import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/boletin_item.dart';
import '../../../providers/notas_provider.dart';

const Map<String, Map<String, dynamic>> _dimensiones = {
  'SER': {'label': 'Ser', 'color': Color(0xFF10B981), 'pct': 10},
  'SAB': {'label': 'Saber', 'color': Color(0xFF3B82F6), 'pct': 40},
  'HAC': {'label': 'Hacer', 'color': Color(0xFFF59E0B), 'pct': 45},
  'AUT': {'label': 'Autoeval.', 'color': Color(0xFF8B5CF6), 'pct': 5},
};

Color _colorPorNota(double? nota, bool isDark) {
  if (nota == null) return isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  if (nota >= 70) return const Color(0xFF10B981);
  if (nota >= 51) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodosAsync = ref.watch(periodosEvaluacionProvider);
    final periodoSeleccionado = ref.watch(periodoSeleccionadoProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Notas')),
      body: periodosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('No se pudieron cargar los trimestres: $e')),
        data: (periodos) {
          if (periodos.isEmpty) {
            return const Center(child: Text('Todavía no hay trimestres configurados.'));
          }
          if (periodoSeleccionado == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(periodoSeleccionadoProvider.notifier).state = periodos.first.id;
            });
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: periodos.map((p) {
                      final activo = p.id == periodoSeleccionado;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.nombre),
                          selected: activo,
                          selectedColor: marca.withValues(alpha: isDark ? 0.28 : 0.15),
                          side: BorderSide(color: activo ? marca : Theme.of(context).dividerColor),
                          labelStyle: TextStyle(
                            color: activo ? marca : null,
                            fontWeight: activo ? FontWeight.w800 : FontWeight.w500,
                          ),
                          onSelected: (_) =>
                          ref.read(periodoSeleccionadoProvider.notifier).state = p.id,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _BoletinList(marca: marca)),
            ],
          );
        },
      ),
    );
  }
}

class _BoletinList extends ConsumerWidget {
  const _BoletinList({required this.marca});
  final Color marca;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boletinAsync = ref.watch(boletinProvider);

    return boletinAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error al cargar el boletín: $e')),
      data: (boletin) {
        if (boletin.isEmpty) {
          return const Center(child: Text('No hay notas registradas para este trimestre.'));
        }

        final aprobadas = boletin.where((b) => b.aprobado).length;
        final reprobadas = boletin.where((b) => !b.aprobado && b.notaFinal != null).length;
        final conNota = boletin.where((b) => b.notaFinal != null).toList();
        final promedio = conNota.isEmpty
            ? null
            : conNota.map((b) => b.notaFinal!).reduce((a, b) => a + b) / conNota.length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _ResumenStats(aprobadas: aprobadas, reprobadas: reprobadas, promedio: promedio),
            const SizedBox(height: 16),
            ...boletin.map((item) => _MateriaCard(item: item)),
          ],
        );
      },
    );
  }
}

class _ResumenStats extends StatelessWidget {
  const _ResumenStats({required this.aprobadas, required this.reprobadas, required this.promedio});
  final int aprobadas;
  final int reprobadas;
  final double? promedio;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = [
      (label: 'Aprobadas', value: '$aprobadas', color: const Color(0xFF10B981)),
      (label: 'Reprobadas', value: '$reprobadas', color: const Color(0xFFEF4444)),
      (label: 'Promedio', value: promedio != null ? promedio!.toStringAsFixed(1) : '—', color: const Color(0xFF3B82F6)),
    ];

    return Row(
      children: stats.map((s) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: s.color.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: s.color.withValues(alpha: 0.25)),
            ),
            child: Column(
              children: [
                Text(
                  s.value,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: s.color),
                ),
                const SizedBox(height: 2),
                Text(
                  s.label,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.item});
  final BoletinItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = _colorPorNota(item.notaFinal, isDark);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.12 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AnilloNota(nota: item.notaFinal, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.materiaNombre,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.aprobado ? 'Aprobado' : 'Reprobado',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Mínimo aprobación: ${item.notaMinima.toStringAsFixed(0)} pts',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500, fontWeight: FontWeight.w600),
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
/// Reemplaza el cuadrado plano por algo con más jerarquía visual.
class _AnilloNota extends StatelessWidget {
  const _AnilloNota({required this.nota, required this.color});
  final double? nota;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final valor = (nota ?? 0) / 100;
    return SizedBox(
      width: 68,
      height: 68,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(68, 68),
            painter: _AnilloPainter(progreso: valor, color: color),
          ),
          nota != null
              ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                nota!.toStringAsFixed(1),
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color),
              ),
              Text('/100', style: TextStyle(fontSize: 8, color: Colors.grey.shade500, fontWeight: FontWeight.w700)),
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
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progreso, false, progressPaint);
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
    final cfg = _dimensiones[codigo]!;
    final Color color = cfg['color'] as Color;
    final double valor = nota ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('${cfg['label']}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade600)),
              const SizedBox(width: 4),
              Text('${cfg['pct']}%', style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              const Spacer(),
              Text(
                nota != null ? nota!.toStringAsFixed(1) : 'Sin datos',
                style: TextStyle(
                  fontSize: nota != null ? 12.5 : 10.5,
                  fontWeight: FontWeight.w900,
                  color: nota != null ? color : Colors.grey.shade400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: valor / 100,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}