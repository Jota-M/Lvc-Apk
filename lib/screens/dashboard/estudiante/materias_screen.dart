import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/materia_resumen.dart';
import '../../../providers/materias_provider.dart';
import 'materia_detalle_screen.dart';

class MateriasScreen extends ConsumerWidget {
  const MateriasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materiasAsync = ref.watch(misMateriasProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis Materias')),
      body: materiasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error al cargar materias: $e')),
        data: (materias) {
          if (materias.isEmpty) {
            return const Center(child: Text('No tenés materias activas registradas.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: materias.length,
            itemBuilder: (context, i) => _MateriaCard(item: materias[i]),
          );
        },
      ),
    );
  }
}

Color _colorMateria(String? hex) {
  if (hex != null) {
    try {
      final h = hex.replaceFirst('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {}
  }
  return const Color(0xFF3B82F6);
}

Color _colorAsistencia(double pct) {
  if (pct >= 85) return const Color(0xFF10B981);
  if (pct >= 70) return const Color(0xFFF59E0B);
  return const Color(0xFFEF4444);
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.item});
  final MateriaResumen item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorMateria(item.materiaColor);
    final progreso = item.totalTemas == 0 ? 0.0 : item.temasCompletados / item.totalTemas;
    final tienePeriodo = item.periodoEvaluacionId != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 5)),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: tienePeriodo
            ? () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => MateriaDetalleScreen(
              materiaNombre: item.materiaNombre,
              gradoMateriaId: item.gradoMateriaId,
              periodoEvaluacionId: item.periodoEvaluacionId!,
            ),
          ),
        )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 36,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        if (item.docenteNombreCompleto.isNotEmpty)
                          Text(
                            item.docenteNombreCompleto,
                            style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                          ),
                      ],
                    ),
                  ),
                  if (item.notaFinal != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          item.notaFinal!.toStringAsFixed(1),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: (item.aprobado ?? false) ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          ),
                        ),
                        Text('nota final', style: TextStyle(fontSize: 9.5, color: Colors.grey.shade500)),
                      ],
                    ),
                  if (tienePeriodo) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              // Progreso de temario
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Progreso temario', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade600)),
                            Text(
                              '${item.temasCompletados}/${item.totalTemas} temas',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progreso,
                            minHeight: 6,
                            backgroundColor: color.withValues(alpha: 0.1),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Chips inferiores: materiales, asistencia
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(icon: Icons.menu_book_outlined, label: '${item.totalMateriales} materiales'),
                  if (item.asistenciasTotal > 0)
                    _InfoChip(
                      icon: Icons.fact_check_outlined,
                      label: '${item.porcentajeAsistencia.toStringAsFixed(0)}% asistencia',
                      color: _colorAsistencia(item.porcentajeAsistencia),
                    ),
                  if (item.trimestreNombre != null)
                    _InfoChip(icon: Icons.calendar_today_outlined, label: item.trimestreNombre!),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.grey.shade600;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: c)),
        ],
      ),
    );
  }
}