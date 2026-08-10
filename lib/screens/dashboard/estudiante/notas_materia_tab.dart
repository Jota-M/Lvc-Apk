import 'package:flutter/material.dart';
import '../../../models/notas_materia.dart';
import '../../../services/estudiante_service.dart';

const Map<String, Color> _dimColores = {
  'SER': Color(0xFF10B981),
  'SAB': Color(0xFF3B82F6),
  'HAC': Color(0xFFF59E0B),
  'AUT': Color(0xFF8B5CF6),
};

/// Detalle de evaluaciones de una materia en un trimestre.
/// Widget "body-only" (sin Scaffold) pensado para vivir dentro de un
/// TabBarView — así lo reusamos tanto en MateriaHubScreen como en
/// cualquier otro lugar que necesite mostrar notas de una materia.
class NotasMateriaTab extends StatelessWidget {
  const NotasMateriaTab({
    super.key,
    required this.gradoMateriaId,
    required this.periodoEvaluacionId,
  });

  final int gradoMateriaId;
  final int? periodoEvaluacionId;

  @override
  Widget build(BuildContext context) {
    if (periodoEvaluacionId == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No hay un trimestre activo para mostrar notas de esta materia.', textAlign: TextAlign.center),
        ),
      );
    }

    return FutureBuilder<NotasPorMateria>(
      future: EstudianteService.notasPorMateria(gradoMateriaId, periodoEvaluacionId!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error al cargar las notas: ${snapshot.error}'));
        }
        final detalle = snapshot.data ?? NotasPorMateria.vacio();
        if (detalle.evaluaciones.isEmpty) {
          return const Center(child: Text('No hay evaluaciones publicadas para este trimestre.'));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (detalle.dimensiones.isNotEmpty) _DimensionesRow(dimensiones: detalle.dimensiones),
            const SizedBox(height: 16),
            ...detalle.evaluaciones.map((ev) => _EvaluacionTile(ev: ev)),
          ],
        );
      },
    );
  }
}

class _DimensionesRow extends StatelessWidget {
  const _DimensionesRow({required this.dimensiones});
  final List<NotaDimension> dimensiones;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: dimensiones.map((d) {
        final color = _dimColores[d.dimensionCodigo] ?? Colors.grey;
        return Container(
          width: 150,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(d.dimensionNombre, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(height: 4),
              Text(
                d.notaPromedio != null ? d.notaPromedio!.toStringAsFixed(1) : '—',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
              ),
              Text('${d.totalEvaluaciones} evaluación(es)', style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600)),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _EvaluacionTile extends StatelessWidget {
  const _EvaluacionTile({required this.ev});
  final EvaluacionNota ev;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _dimColores[ev.dimensionCodigo] ?? Colors.grey;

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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ev.evaluacionNombre, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                      child: Text(ev.dimensionNombre, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color)),
                    ),
                    if (ev.estaAusente) ...[
                      const SizedBox(width: 6),
                      const Text('Ausente', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))),
                    ],
                  ],
                ),
              ],
            ),
          ),
          if (ev.puntajeObtenido != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${ev.puntajeObtenido!.toStringAsFixed(1)}/${ev.puntajeMaximo.toStringAsFixed(0)}',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: color),
                ),
                if (ev.notaSobre100 != null)
                  Text('${ev.notaSobre100!.toStringAsFixed(0)}%', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              ],
            )
          else
            Text('Sin calificar', style: TextStyle(fontSize: 12, color: Colors.grey.shade400)),
        ],
      ),
    );
  }
}