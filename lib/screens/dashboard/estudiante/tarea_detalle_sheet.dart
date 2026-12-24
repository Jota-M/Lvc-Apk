import '../../../services/estudiante_service.dart';
import 'package:flutter/material.dart';
import '../../../models/tarea.dart';
import 'pdf_viewer_screen.dart';
import 'image_viewer_screen.dart';
import 'rendir_examen_screen.dart';

const Map<String, Color> _dimColores = {
  'SER': Color(0xFF10B981),
  'SAB': Color(0xFF3B82F6),
  'HAC': Color(0xFFF59E0B),
  'AUT': Color(0xFF8B5CF6),
};

Future<bool?> mostrarDetalleTarea(BuildContext context, TareaEstudiante tarea) {
  return showModalBottomSheet<bool>(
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

              if (tarea.esVirtual) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0288D1).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFF0288D1).withValues(alpha: 0.25)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.computer_rounded, color: Color(0xFF0288D1), size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Examen Virtual en Línea',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: Color(0xFF0288D1)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tarea.duracionMinutos != null
                            ? '⏱️ Duración: ${tarea.duracionMinutos} minutos desde que inicias.'
                            : '⏱️ Sin límite de tiempo configurado.',
                        style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.75)),
                      ),
                      if (tarea.estadoCalculado != EstadoTarea.entregado) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0288D1),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RendirExamenScreen(
                                    evaluacionId: tarea.evaluacionId,
                                    evaluacionNombre: tarea.evaluacionNombre,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Comenzar Examen Virtual',
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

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
                        errorBuilder: (_, _, _) => Container(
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
              if (tarea.dimensionCodigo == 'AUT' || tarea.dimensionCodigo == 'AUTO') ...[
                const _SeccionTitulo('Autoevaluación'),
                const SizedBox(height: 8),
                _AutoevaluacionForm(tarea: tarea),
              ] else ...[
                const _SeccionTitulo('Calificación'),
                const SizedBox(height: 8),
                _CalificacionBox(tarea: tarea, tiene: tieneCalificacion, color: color),
              ],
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

class _AutoevaluacionForm extends StatefulWidget {
  const _AutoevaluacionForm({required this.tarea});
  final TareaEstudiante tarea;

  @override
  State<_AutoevaluacionForm> createState() => _AutoevaluacionFormState();
}

class _AutoevaluacionFormState extends State<_AutoevaluacionForm> {
  int? _puntaje;
  late final TextEditingController _aprendizajesCtrl;
  late final TextEditingController _dificultadesCtrl;
  late final TextEditingController _metasCtrl;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    if (widget.tarea.puntajeObtenido != null) {
      _puntaje = widget.tarea.puntajeObtenido!.round().clamp(1, 5);
    }

    String q1 = '';
    String q2 = '';
    String q3 = '';
    final obs = widget.tarea.observacionDocente;
    if (obs != null && obs.trim().isNotEmpty) {
      final mA = RegExp(r'• Aprendizaje:\s*([^\n]+)').firstMatch(obs);
      final mD = RegExp(r'• Dificultades:\s*([^\n]+)').firstMatch(obs);
      final mM = RegExp(r'• Metas:\s*([^\n]+)').firstMatch(obs);
      if (mA != null) q1 = mA.group(1)?.trim() ?? '';
      if (mD != null) q2 = mD.group(1)?.trim() ?? '';
      if (mM != null) q3 = mM.group(1)?.trim() ?? '';
      if (mA == null && mD == null && mM == null) {
        q1 = obs.trim();
      }
    }
    _aprendizajesCtrl = TextEditingController(text: q1);
    _dificultadesCtrl = TextEditingController(text: q2);
    _metasCtrl = TextEditingController(text: q3);
  }

  @override
  void dispose() {
    _aprendizajesCtrl.dispose();
    _dificultadesCtrl.dispose();
    _metasCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_puntaje == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona un nivel de autoevaluación (1 al 5).'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    if (_aprendizajesCtrl.text.trim().isEmpty ||
        _dificultadesCtrl.text.trim().isEmpty ||
        _metasCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, responde las 3 preguntas de reflexión.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await EstudianteService.enviarAutoevaluacion(
        evaluacionId: widget.tarea.evaluacionId,
        puntaje: _puntaje!.toDouble(),
        respuestas: {
          'aprendizajes': _aprendizajesCtrl.text.trim(),
          'dificultades': _dificultadesCtrl.text.trim(),
          'metas': _metasCtrl.text.trim(),
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Autoevaluación registrada correctamente!'),
          backgroundColor: Color(0xFF10B981),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al registrar autoevaluación: $e'),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF8B5CF6);
    final theme = Theme.of(context);
    final esModoOscuro = theme.brightness == Brightness.dark;

    final niveles = [
      (5, '5 pts', 'Excelente', '🌟', const Color(0xFF10B981), 'Cumplí todas mis metas y demostré compromiso total.'),
      (4, '4 pts', 'Muy bueno', '✨', const Color(0xFF3B82F6), 'Buen desempeño y dedicación constante.'),
      (3, '3 pts', 'Aceptable', '👍', const Color(0xFFF59E0B), 'Cumplí con lo básico, con esfuerzo regular.'),
      (2, '2 pts', 'En desarrollo', '⚠️', const Color(0xFFEA580C), 'Me costó cumplir varios objetivos.'),
      (1, '1 pt', 'Necesito mejorar', '🛑', const Color(0xFFEF4444), 'Poca participación y compromiso personal.'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner informativo
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: primaryPurple.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: primaryPurple.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.psychology_outlined, color: primaryPurple, size: 22),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Evaluación Formativa y Reflexiva',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: primaryPurple),
                    ),
                  ),
                  if (widget.tarea.puntajeObtenido != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: primaryPurple.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Actual: ${widget.tarea.puntajeObtenido!.toStringAsFixed(0)}/5 pts',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11, color: primaryPurple),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'La autoevaluación equivale al 5% de tu calificación trimestral (sobre 5 puntos según Ley 070). Selecciona tu desempeño honestamente y completa la reflexión.',
                style: TextStyle(fontSize: 12, height: 1.35, color: esModoOscuro ? Colors.grey.shade300 : Colors.grey.shade700),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),
        Text(
          '1. SELECCIONA TU NIVEL (1 A 5 PUNTOS)',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.grey.shade500, letterSpacing: 0.3),
        ),
        const SizedBox(height: 8),

        // Opciones de nivel
        ...niveles.map((n) {
          final (pts, badge, titulo, emoji, colorNivel, desc) = n;
          final isSelected = _puntaje == pts;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => setState(() => _puntaje = pts),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? colorNivel.withValues(alpha: esModoOscuro ? 0.2 : 0.08)
                      : (esModoOscuro ? Colors.grey.shade900 : Colors.grey.shade50),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? colorNivel : (esModoOscuro ? Colors.grey.shade800 : Colors.grey.shade200),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                titulo,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: isSelected ? colorNivel : null,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colorNivel.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  badge,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 11,
                                    color: colorNivel,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            desc,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: esModoOscuro ? Colors.grey.shade400 : Colors.grey.shade600,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Radio<int>(
                      value: pts,
                      groupValue: _puntaje,
                      activeColor: colorNivel,
                      onChanged: (val) => setState(() => _puntaje = val),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 14),
        Text(
          '2. PREGUNTAS DE REFLEXIÓN (OBLIGATORIAS)',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.grey.shade500, letterSpacing: 0.3),
        ),
        const SizedBox(height: 10),

        _campoPregunta(
          numero: '1',
          pregunta: '¿Qué aprendí en esta materia durante este trimestre?',
          hint: 'Escribe tus aprendizajes más importantes o temas nuevos...',
          controller: _aprendizajesCtrl,
        ),
        const SizedBox(height: 10),

        _campoPregunta(
          numero: '2',
          pregunta: '¿Cuáles fueron mis mayores dificultades y cómo logré superarlas?',
          hint: 'Dificultades con tareas, comprensión, estudio y qué hiciste...',
          controller: _dificultadesCtrl,
        ),
        const SizedBox(height: 10),

        _campoPregunta(
          numero: '3',
          pregunta: '¿Qué metas o compromisos asumo para el próximo período?',
          hint: 'Compromisos claros de mejora, hábitos de estudio, participación...',
          controller: _metasCtrl,
        ),

        const SizedBox(height: 20),

        // Botón de envío
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryPurple,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 2,
            ),
            onPressed: _guardando ? null : _enviar,
            icon: _guardando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.check_circle_outline_rounded, size: 20),
            label: Text(
              _guardando
                  ? 'Guardando...'
                  : (widget.tarea.puntajeObtenido != null
                      ? 'Actualizar mi Autoevaluación'
                      : 'Registrar mi Autoevaluación'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _campoPregunta({
    required String numero,
    required String pregunta,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Text(
                numero,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF8B5CF6)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                pregunta,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, height: 1.3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: 2,
          minLines: 2,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark
                ? Colors.grey.shade900
                : Colors.grey.shade100,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF8B5CF6), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
