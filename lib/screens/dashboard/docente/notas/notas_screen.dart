// screens/dashboard/docente/notas/notas_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'materia_notas_detalle_screen.dart';

class NotasScreen extends ConsumerWidget {
  const NotasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final materiasAsync = ref.watch(misMateriasNotasProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notas y Calificaciones')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(misMateriasNotasProvider),
        child: materiasAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              Padding(padding: const EdgeInsets.all(24), child: Text('No se pudo cargar tus materias: $e')),
            ],
          ),
          data: (materias) {
            if (materias.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No tenés materias asignadas para este período académico.'),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: materias.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, i) => _MateriaCard(materia: materias[i]),
            );
          },
        ),
      ),
    );
  }
}

class _MateriaCard extends StatelessWidget {
  const _MateriaCard({required this.materia});
  final MateriaDocenteNotas materia;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = LinearGradient(colors: [theme.colorScheme.primary, theme.colorScheme.secondary]);
    final totalCalificados = materia.aprobados + materia.reprobados;
    final pctAprobados = totalCalificados == 0 ? 0.0 : materia.aprobados / totalCalificados;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MateriaNotasDetalleScreen(materia: materia)),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.menu_book_rounded, size: 18, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(materia.materiaNombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(
                        '${materia.gradoNombre} "${materia.paraleloNombre}" · ${materia.trimestreNombre ?? materia.periodoNombre}',
                        style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MiniStat(label: 'Estudiantes', valor: materia.totalEstudiantes, color: const Color(0xFF3B82F6)),
                _MiniStat(label: 'Evaluaciones', valor: materia.totalEvaluaciones, color: const Color(0xFF8B5CF6)),
                _MiniStat(label: 'Notas', valor: materia.calificacionesRegistradas, color: theme.colorScheme.primary),
              ],
            ),
            if (totalCalificados > 0) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Aprobados', style: TextStyle(fontSize: 11.5, color: Colors.grey, fontWeight: FontWeight.w600)),
                  Text('${materia.aprobados} / $totalCalificados',
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF10B981))),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: pctAprobados,
                  minHeight: 5,
                  backgroundColor: theme.dividerColor.withValues(alpha: 0.15),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF10B981)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.valor, required this.color});
  final String label;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$valor', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: const TextStyle(fontSize: 9.5, color: Colors.grey)),
        ],
      ),
    );
  }
}