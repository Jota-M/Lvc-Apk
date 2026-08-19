// screens/dashboard/docente/notas/materia_notas_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import 'calificaciones_screen.dart';
import 'nueva_evaluacion_screen.dart';

class MateriaNotasDetalleScreen extends StatelessWidget {
  const MateriaNotasDetalleScreen({super.key, required this.materia});
  final MateriaDocenteNotas materia;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(materia.materiaNombre, overflow: TextOverflow.ellipsis)),
      body: _EvaluacionesTab(materia: materia),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => NuevaEvaluacionScreen(materia: materia)),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nueva evaluación'),
      ),
    );
  }
}

// ═══════════════════════════════════ EVALUACIONES ═════════════════════════

class _EvaluacionesTab extends ConsumerWidget {
  const _EvaluacionesTab({required this.materia});
  final MateriaDocenteNotas materia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final evaluacionesAsync = ref.watch(
      evaluacionesProvider((asignacionId: materia.asignacionId, periodoEvaluacionId: materia.periodoEvaluacionId)),
    );
    final theme = Theme.of(context);

    return evaluacionesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Error: $e'))),
      data: (evaluaciones) {
        if (evaluaciones.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text('Todavía no creaste evaluaciones para esta materia. Usá la pestaña "Nueva evaluación".',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            ),
          );
        }
        // Agrupamos por dimensión, mismo orden que la web: SER, SAB, HAC, AUT
        final grupos = <CodigoDimension, List<Evaluacion>>{};
        for (final ev in evaluaciones) {
          final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
          grupos.putIfAbsent(dim, () => []).add(ev);
        }
        final orden = [CodigoDimension.ser, CodigoDimension.sab, CodigoDimension.hac, CodigoDimension.aut];

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(
            evaluacionesProvider((asignacionId: materia.asignacionId, periodoEvaluacionId: materia.periodoEvaluacionId)),
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final dim in orden)
                if (grupos[dim]?.isNotEmpty ?? false) ...[
                  _EncabezadoDimension(dim: dim),
                  const SizedBox(height: 8),
                  ...grupos[dim]!.map((ev) => _EvaluacionTile(ev: ev)),
                  const SizedBox(height: 16),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _EncabezadoDimension extends StatelessWidget {
  const _EncabezadoDimension({required this.dim});
  final CodigoDimension dim;

  @override
  Widget build(BuildContext context) {
    final cfg = dimensionesConfig[dim]!;
    final color = Color(cfg.colorHex);
    return Row(
      children: [
        Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text('${cfg.label} (${cfg.porcentaje}%)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: color)),
      ],
    );
  }
}

class _EvaluacionTile extends StatelessWidget {
  const _EvaluacionTile({required this.ev});
  final Evaluacion ev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dim = ev.dimensionCodigo ?? CodigoDimension.sab;
    final color = Color(dimensionesConfig[dim]!.colorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CalificacionesScreen(evaluacion: ev)),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              if (ev.tipo != null) Text(ev.tipo!.label.split(' ').first, style: const TextStyle(fontSize: 18)),
              if (ev.tipo != null) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ev.nombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    Text(
                      '${ev.tipo != null ? ev.tipo!.label.split(' ').skip(1).join(' ') : 'Evaluación'} · Máx. ${ev.puntajeMaximo.toStringAsFixed(0)} pts${ev.fecha != null ? ' · ${ev.fecha}' : ''}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Ver notas', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}