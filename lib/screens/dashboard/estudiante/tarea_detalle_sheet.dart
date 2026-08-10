import 'package:flutter/material.dart';
import '../../../models/tarea.dart';
import 'pdf_viewer_screen.dart';
import 'image_viewer_screen.dart';

const Map<String, Color> _dimColores = {
  'SER': Color(0xFF10B981),
  'SAB': Color(0xFF3B82F6),
  'HAC': Color(0xFFF59E0B),
  'AUT': Color(0xFF8B5CF6),
};

Future<void> mostrarDetalleTarea(BuildContext context, TareaEstudiante tarea) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TareaDetalleSheet(tarea: tarea),
  );
}

class _TareaDetalleSheet extends StatelessWidget {
  const _TareaDetalleSheet({required this.tarea});
  final TareaEstudiante tarea;


  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _dimColores[tarea.dimensionCodigo] ?? Colors.blueGrey;
    final tieneCalificacion = tarea.puntajeObtenido != null;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(4)),
                ),
              ),

              // ── Materia + dimensión ──
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                    child: Text(tarea.materiaNombre, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color)),
                  ),
                  const SizedBox(width: 8),
                  Text(tarea.dimensionNombre, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
                  if (tarea.tipo != null) ...[
                    const SizedBox(width: 8),
                    Text('· ${tarea.tipo}', style: TextStyle(fontSize: 11.5, color: Colors.grey.shade500)),
                  ],
                ],
              ),
              const SizedBox(height: 10),

              // ── Título ──
              Text(tarea.evaluacionNombre, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
              const SizedBox(height: 4),
              Text(
                'Vale ${tarea.puntajeMaximo.toStringAsFixed(0)} pts'
                    '${tarea.pesoEnDimension != null ? ' · ${tarea.pesoEnDimension!.toStringAsFixed(0)}% de ${tarea.dimensionNombre}' : ''}',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600, fontWeight: FontWeight.w600),
              ),

              const SizedBox(height: 18),

              // ── Fechas ──
              _SeccionFechas(tarea: tarea),

              if (tarea.descripcion != null && tarea.descripcion!.trim().isNotEmpty) ...[
                const SizedBox(height: 18),
                const _SeccionTitulo('Descripción'),
                const SizedBox(height: 6),
                Text(tarea.descripcion!, style: const TextStyle(fontSize: 14, height: 1.4)),
              ],

              if (tarea.instrucciones != null && tarea.instrucciones!.trim().isNotEmpty) ...[
                const SizedBox(height: 18),
                const _SeccionTitulo('Instrucciones'),
                const SizedBox(height: 6),
                Text(tarea.instrucciones!, style: const TextStyle(fontSize: 14, height: 1.4)),
              ],

              if (tarea.fotoUrl != null || tarea.pdfUrl != null) ...[
                const SizedBox(height: 18),
                const _SeccionTitulo('Adjuntos'),
                const SizedBox(height: 8),
                if (tarea.fotoUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ImageViewerScreen(url: tarea.fotoUrl!, titulo: tarea.evaluacionNombre),
                        ),
                      ),
                      child: Image.network(
                        tarea.fotoUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 180,
                        errorBuilder: (_, __, ___) => Container(
                          height: 100,
                          color: Colors.grey.shade200,
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (tarea.pdfUrl != null)
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PdfViewerScreen(url: tarea.pdfUrl!, titulo: tarea.evaluacionNombre),
                      ),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Ver PDF'),
                  ),
              ],

              const SizedBox(height: 18),
              const _SeccionTitulo('Calificación'),
              const SizedBox(height: 8),
              _CalificacionBox(tarea: tarea, tiene: tieneCalificacion, color: color),
            ],
          ),
        );
      },
    );
  }
}

class _SeccionTitulo extends StatelessWidget {
  const _SeccionTitulo(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.grey.shade500, letterSpacing: 0.3),
  );
}

class _SeccionFechas extends StatelessWidget {
  const _SeccionFechas({required this.tarea});
  final TareaEstudiante tarea;

  String _fmt(String iso) {
    try {
      final d = DateTime.parse(iso);
      return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      if (tarea.fechaEvaluacion != null) (Icons.event_outlined, 'Fecha de evaluación', _fmt(tarea.fechaEvaluacion!)),
      if (tarea.fechaLimite != null) (Icons.timer_outlined, 'Fecha límite de entrega', _fmt(tarea.fechaLimite!)),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      children: items.map((i) {
        final (icon, label, valor) = i;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Icon(icon, size: 15, color: Colors.grey.shade500),
              const SizedBox(width: 8),
              Text('$label: ', style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
              Text(valor, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _CalificacionBox extends StatelessWidget {
  const _CalificacionBox({required this.tarea, required this.tiene, required this.color});
  final TareaEstudiante tarea;
  final bool tiene;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (tarea.estaAusente) {
      return _box(
        color: const Color(0xFF6B7280),
        child: const Text('Marcado como ausente en esta evaluación.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      );
    }

    if (!tiene) {
      return _box(
        color: const Color(0xFFF59E0B),
        child: const Text('Todavía no fue calificada por el docente.', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      );
    }

    return _box(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${tarea.puntajeObtenido!.toStringAsFixed(1)} / ${tarea.puntajeMaximo.toStringAsFixed(0)}',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color),
              ),
              if (tarea.notaSobre100 != null) ...[
                const SizedBox(width: 8),
                Text('(${tarea.notaSobre100!.toStringAsFixed(0)}%)', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
              ],
            ],
          ),
          if (tarea.observacionDocente != null && tarea.observacionDocente!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Observación del docente:',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 3),
            Text(tarea.observacionDocente!, style: const TextStyle(fontSize: 13, height: 1.4)),
          ],
        ],
      ),
    );
  }

  Widget _box({required Color color, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: child,
    );
  }
}