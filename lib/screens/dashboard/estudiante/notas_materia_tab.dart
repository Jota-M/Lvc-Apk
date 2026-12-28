import 'package:flutter/material.dart';
import '../../../models/notas_materia.dart';
import '../../../services/estudiante_service.dart';
import 'widgets/estudiante_module_ui.dart';

const Map<String, Color> _dimColores = {
  'SER': Color(0xFF10B981),
  'SAB': Color(0xFF3B82F6),
  'HAC': Color(0xFFF59E0B),
  'AUT': Color(0xFF8B5CF6),
};

/// Detalle de evaluaciones de una materia en un trimestre.
/// Widget "body-only" (sin Scaffold) pensado para vivir dentro de un TabBarView.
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
    final p = SelectorHijosPalette.of(context);

    if (periodoEvaluacionId == null) {
      return const SelectorHijosStateCard(
        icon: Icons.calendar_today_outlined,
        mensaje:
            'No hay un trimestre activo para mostrar notas de esta materia.',
      );
    }

    return FutureBuilder<NotasPorMateria>(
      future: EstudianteService.notasPorMateria(
        gradoMateriaId,
        periodoEvaluacionId!,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator(color: p.accent));
        }
        if (snapshot.hasError) {
          return SelectorHijosStateCard(
            icon: Icons.cloud_off_rounded,
            mensaje: 'Error al cargar las notas.\n${snapshot.error}',
          );
        }
        final detalle = snapshot.data ?? NotasPorMateria.vacio();
        if (detalle.evaluaciones.isEmpty) {
          return const SelectorHijosStateCard(
            icon: Icons.assignment_outlined,
            mensaje: 'No hay evaluaciones publicadas para este trimestre.',
          );
        }

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            if (detalle.dimensiones.isNotEmpty) ...[
              _DimensionesGrid(dimensiones: detalle.dimensiones),
              const SizedBox(height: 18),
            ],
            EstudianteSectionHeader(
              icon: Icons.assignment_turned_in_rounded,
              titulo: 'Evaluaciones',
              countLabel: '${detalle.evaluaciones.length}',
            ),
            const SizedBox(height: 12),
            ...detalle.evaluaciones.map((ev) => _EvaluacionTile(ev: ev)),
          ],
        );
      },
    );
  }
}

class _DimensionesGrid extends StatelessWidget {
  const _DimensionesGrid({required this.dimensiones});
  final List<NotaDimension> dimensiones;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.85,
      children: dimensiones.map((d) {
        final color = _dimColores[d.dimensionCodigo] ?? p.accent;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: color.withValues(alpha: p.isDark ? 0.28 : 0.20),
            ),
            boxShadow: [
              BoxShadow(
                color: p.isDark
                    ? Colors.black.withValues(alpha: 0.30)
                    : color.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                d.dimensionNombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                d.notaPromedio != null ? d.notaPromedio!.toStringAsFixed(1) : '—',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  color: color,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                '${d.totalEvaluaciones} evaluación${d.totalEvaluaciones == 1 ? '' : 'es'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.8,
                  fontWeight: FontWeight.w600,
                  color: p.subtitleColor,
                ),
              ),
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
    final p = SelectorHijosPalette.of(context);
    final color = _dimColores[ev.dimensionCodigo] ?? p.accent;

    return EstudianteSurfaceCard(
      accentOverride: color,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      child: Row(
        children: [
          Container(
            width: 5,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ev.evaluacionNombre,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: p.titleColor,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    EstudianteBadgePill(
                      label: ev.dimensionNombre,
                      color: color,
                    ),
                    if (ev.estaAusente)
                      const EstudianteBadgePill(
                        label: 'Ausente',
                        color: Color(0xFFEF4444),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (ev.puntajeObtenido != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${ev.puntajeObtenido!.toStringAsFixed(1)}/${ev.puntajeMaximo.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: color,
                  ),
                ),
                if (ev.notaSobre100 != null)
                  Text(
                    '${ev.notaSobre100!.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w600,
                      color: p.subtitleColor,
                    ),
                  ),
              ],
            )
          else
            Text(
              'Sin calificar',
              style: TextStyle(
                fontSize: 11.8,
                fontWeight: FontWeight.w600,
                color: p.subtitleColor,
              ),
            ),
        ],
      ),
    );
  }
}
