import 'package:flutter/material.dart';
import '../models/boletin_item.dart';
import 'boletin_view.dart' show colorPorNota;

/// Vista general del boletín de un trimestre.
/// Muestra un resumen ejecutivo y una lista de materias enfocada
/// exclusivamente en la nota final de cada una, sin desglosar dimensiones.
class BoletinGeneralView extends StatelessWidget {
  const BoletinGeneralView({super.key, required this.boletin});

  final List<BoletinItem> boletin;

  @override
  Widget build(BuildContext context) {
    if (boletin.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.assignment_outlined, size: 54, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              const Text(
                'No hay notas registradas para este trimestre.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    final aprobadas = boletin.where((b) => b.aprobado).length;
    final reprobadas = boletin.where((b) => !b.aprobado && b.notaFinal != null).length;
    final pendientes = boletin.where((b) => b.notaFinal == null).length;
    final conNota = boletin.where((b) => b.notaFinal != null).toList();
    final promedio = conNota.isEmpty
        ? null
        : conNota.map((b) => b.notaFinal!).reduce((a, b) => a + b) / conNota.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _ResumenGeneralStats(
          aprobadas: aprobadas,
          reprobadas: reprobadas,
          pendientes: pendientes,
          promedio: promedio,
          totalMaterias: boletin.length,
        ),
        const SizedBox(height: 16),
        ...boletin.map((item) => _MateriaGeneralCard(item: item)),
      ],
    );
  }
}

class _ResumenGeneralStats extends StatelessWidget {
  const _ResumenGeneralStats({
    required this.aprobadas,
    required this.reprobadas,
    required this.pendientes,
    required this.promedio,
    required this.totalMaterias,
  });

  final int aprobadas;
  final int reprobadas;
  final int pendientes;
  final double? promedio;
  final int totalMaterias;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final promedioColor = colorPorNota(promedio, isDark);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: isDark ? 0.15 : 0.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Promedio general destacado
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  decoration: BoxDecoration(
                    color: promedioColor.withValues(alpha: isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: promedioColor.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        promedio != null ? promedio!.toStringAsFixed(1) : '—',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: promedioColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Promedio General',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Resumen aprobadas / reprobadas
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _MiniStatRow(
                      icon: Icons.check_circle_outline_rounded,
                      color: const Color(0xFF10B981),
                      label: 'Aprobadas',
                      value: '$aprobadas / $totalMaterias',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 6),
                    _MiniStatRow(
                      icon: Icons.highlight_off_rounded,
                      color: const Color(0xFFEF4444),
                      label: 'Reprobadas',
                      value: '$reprobadas',
                      isDark: isDark,
                    ),
                    if (pendientes > 0) ...[
                      const SizedBox(height: 6),
                      _MiniStatRow(
                        icon: Icons.schedule_rounded,
                        color: Colors.grey,
                        label: 'Pendientes',
                        value: '$pendientes',
                        isDark: isDark,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStatRow extends StatelessWidget {
  const _MiniStatRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.isDark,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MateriaGeneralCard extends StatelessWidget {
  const _MateriaGeneralCard({required this.item});

  final BoletinItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = colorPorNota(item.notaFinal, isDark);
    final progreso = item.notaFinal != null ? (item.notaFinal! / 100).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: isDark ? 0.08 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Icono de materia
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isDark ? 0.18 : 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: color.withValues(alpha: 0.25)),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 20,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Nombre y código de materia
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.materiaNombre,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (item.materiaCodigo.isNotEmpty) ...[
                            Text(
                              item.materiaCodigo,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '•',
                              style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            'Mín. ${item.notaMinima.toStringAsFixed(0)} pts',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Nota Final destacada
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            item.notaFinal != null ? item.notaFinal!.toStringAsFixed(1) : '—',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: color,
                            ),
                          ),
                          if (item.notaFinal != null)
                            Text(
                              '/100',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: color.withValues(alpha: 0.7),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.notaFinal == null
                          ? 'Pendiente'
                          : (item.aprobado ? 'Aprobado' : 'Reprobado'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Barra de progreso de la nota final
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progreso,
                minHeight: 6,
                backgroundColor: color.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
