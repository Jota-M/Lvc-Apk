// screens/dashboard/docente/notas/widgets/tarjeta_pregunta_docente.dart

import 'package:flutter/material.dart';
import 'package:lvc_platform/models/examen_virtual_docente.dart';
import 'visor_imagen_adjunta_dialog.dart';

class TarjetaPreguntaDocente extends StatefulWidget {
  const TarjetaPreguntaDocente({
    super.key,
    required this.index,
    required this.pregunta,
    required this.localPuntos,
    required this.localFeedback,
    required this.onPuntosChanged,
    required this.onFeedbackChanged,
    required this.onGuardar,
    this.guardando = false,
  });

  final int index;
  final PreguntaRespuestaDocente pregunta;
  final double localPuntos;
  final String localFeedback;
  final ValueChanged<double> onPuntosChanged;
  final ValueChanged<String> onFeedbackChanged;
  final VoidCallback onGuardar;
  final bool guardando;

  @override
  State<TarjetaPreguntaDocente> createState() => _TarjetaPreguntaDocenteState();
}

class _TarjetaPreguntaDocenteState extends State<TarjetaPreguntaDocente> {
  late TextEditingController _puntosCtrl;
  late TextEditingController _feedbackCtrl;

  @override
  void initState() {
    super.initState();
    _puntosCtrl = TextEditingController(
      text: widget.localPuntos % 1 == 0 ? widget.localPuntos.toInt().toString() : widget.localPuntos.toString(),
    );
    _feedbackCtrl = TextEditingController(text: widget.localFeedback);
  }

  @override
  void didUpdateWidget(covariant TarjetaPreguntaDocente oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localPuntos != widget.localPuntos) {
      final txt = widget.localPuntos % 1 == 0 ? widget.localPuntos.toInt().toString() : widget.localPuntos.toString();
      if (_puntosCtrl.text != txt) {
        _puntosCtrl.text = txt;
      }
    }
    if (oldWidget.localFeedback != widget.localFeedback && _feedbackCtrl.text != widget.localFeedback) {
      _feedbackCtrl.text = widget.localFeedback;
    }
  }

  @override
  void dispose() {
    _puntosCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final p = widget.pregunta;

    final esSubjetiva = p.esSubjetiva;
    final esAciertoObjetivo = !esSubjetiva && (p.esCorrecta == true);

    Color borderColor;
    Color bgColor;

    if (!esSubjetiva) {
      if (esAciertoObjetivo) {
        borderColor = const Color(0xFF10B981).withValues(alpha: 0.5);
        bgColor = isDark ? const Color(0xFF10B981).withValues(alpha: 0.04) : const Color(0xFFF0FDF4);
      } else {
        borderColor = const Color(0xFFEF4444).withValues(alpha: 0.5);
        bgColor = isDark ? const Color(0xFFEF4444).withValues(alpha: 0.04) : const Color(0xFFFEF2F2);
      }
    } else {
      if (p.puntajeObtenido != null && p.puntajeObtenido! > 0) {
        borderColor = const Color(0xFF10B981).withValues(alpha: 0.4);
        bgColor = isDark ? const Color(0xFF10B981).withValues(alpha: 0.03) : const Color(0xFFF0FDF4);
      } else if (p.puntajeObtenido == 0) {
        borderColor = const Color(0xFFEF4444).withValues(alpha: 0.4);
        bgColor = isDark ? const Color(0xFFEF4444).withValues(alpha: 0.03) : const Color(0xFFFEF2F2);
      } else {
        borderColor = const Color(0xFFF59E0B).withValues(alpha: 0.35);
        bgColor = isDark ? const Color(0xFFF59E0B).withValues(alpha: 0.02) : const Color(0xFFFFFBEB);
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera de la pregunta
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: !esSubjetiva
                          ? (esAciertoObjetivo
                              ? const Color(0xFF10B981).withValues(alpha: 0.2)
                              : const Color(0xFFEF4444).withValues(alpha: 0.2))
                          : const Color(0xFFF59E0B).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: !esSubjetiva
                            ? (esAciertoObjetivo ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                            : const Color(0xFFF59E0B),
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${widget.index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                        color: !esSubjetiva
                            ? (esAciertoObjetivo ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                            : const Color(0xFFF59E0B),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      p.tipo.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),

              // Chip de Puntos y Estado
              if (!esSubjetiva)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: esAciertoObjetivo
                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                        : const Color(0xFFEF4444).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        esAciertoObjetivo ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        size: 14,
                        color: esAciertoObjetivo ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        esAciertoObjetivo
                            ? 'Correcta · ${p.puntosMaximos.toStringAsFixed(0)}/${p.puntosMaximos.toStringAsFixed(0)} pts'
                            : 'Incorrecta · 0/${p.puntosMaximos.toStringAsFixed(0)} pts',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: esAciertoObjetivo ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (p.puntajeObtenido ?? 0) > 0
                        ? const Color(0xFF10B981).withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${(widget.localPuntos).toStringAsFixed(0)} / ${p.puntosMaximos.toStringAsFixed(0)} pts',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: (widget.localPuntos) > 0 ? const Color(0xFF10B981) : Colors.grey,
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Enunciado
          Text(
            p.pregunta,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, height: 1.3),
          ),

          const SizedBox(height: 12),

          // ── Render para Preguntas Objetivas (Opción múltiple / V o F) ──
          if (!esSubjetiva && p.opciones.isNotEmpty) ...[
            Column(
              children: p.opciones.asMap().entries.map((entry) {
                final opIdx = entry.key;
                final opText = entry.value;

                final esLaElegida = p.respuestaOpcion == opIdx;
                final esLaCorrecta = p.respuestaCorrecta == opIdx;

                Color itemBg = isDark ? Colors.white.withValues(alpha: 0.03) : Colors.black.withValues(alpha: 0.02);
                Border borderItem = Border.all(color: isDark ? Colors.white12 : Colors.black12, width: 1.2);
                Color textColor = isDark ? Colors.white : Colors.black87;

                if (esLaElegida && esLaCorrecta) {
                  itemBg = isDark ? const Color(0xFF10B981).withValues(alpha: 0.2) : const Color(0xFFD1FAE5);
                  borderItem = Border.all(color: const Color(0xFF10B981), width: 1.8);
                  textColor = const Color(0xFF10B981);
                } else if (esLaElegida && !esLaCorrecta) {
                  itemBg = isDark ? const Color(0xFFEF4444).withValues(alpha: 0.2) : const Color(0xFFFEE2E2);
                  borderItem = Border.all(color: const Color(0xFFEF4444), width: 1.8);
                  textColor = const Color(0xFFEF4444);
                } else if (!esLaElegida && esLaCorrecta) {
                  itemBg = isDark ? const Color(0xFF10B981).withValues(alpha: 0.1) : const Color(0xFFECFDF5);
                  borderItem = Border.all(color: const Color(0xFF10B981), width: 1.5);
                  textColor = const Color(0xFF10B981);
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: itemBg,
                    borderRadius: BorderRadius.circular(10),
                    border: borderItem,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2, right: 8),
                            child: esLaElegida && esLaCorrecta
                                ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18)
                                : esLaElegida && !esLaCorrecta
                                    ? const Icon(Icons.cancel_rounded, color: Color(0xFFEF4444), size: 18)
                                    : esLaCorrecta
                                        ? const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF10B981), size: 18)
                                        : Icon(Icons.radio_button_unchecked_rounded,
                                            size: 16, color: isDark ? Colors.white30 : Colors.black26),
                          ),
                          Expanded(
                            child: Text(
                              opText,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: esLaElegida || esLaCorrecta ? FontWeight.w800 : FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Badge inferior adaptativo sin desbordamiento
                      if (esLaElegida && esLaCorrecta) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(left: 26),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_rounded, color: Colors.white, size: 12),
                                SizedBox(width: 4),
                                Text(
                                  'Resp. del estudiante (Correcta)',
                                  style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (esLaElegida && !esLaCorrecta) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(left: 26),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.close_rounded, color: Colors.white, size: 12),
                                SizedBox(width: 4),
                                Text(
                                  'Resp. del estudiante (Incorrecta)',
                                  style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ] else if (!esLaElegida && esLaCorrecta) ...[
                        const SizedBox(height: 6),
                        Padding(
                          padding: const EdgeInsets.only(left: 26),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFF10B981), width: 1.2),
                            ),
                            child: const Text(
                              'Respuesta correcta oficial',
                              style: TextStyle(color: Color(0xFF10B981), fontSize: 10.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),

            if (!p.respondio) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Color(0xFFEF4444), size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'El estudiante no respondió a esta pregunta (0 puntos).',
                        style: TextStyle(color: Color(0xFFEF4444), fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],

          // ── Render para Preguntas Subjetivas (Desarrollo / Respuesta Corta) ──
          if (esSubjetiva) ...[
            Text(
              'RESPUESTA DEL ESTUDIANTE:',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 6),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
              ),
              child: p.respuestaTexto != null && p.respuestaTexto!.trim().isNotEmpty
                  ? Text(
                      p.respuestaTexto!,
                      style: const TextStyle(fontSize: 13.5, height: 1.4),
                    )
                  : const Text(
                      'El estudiante no escribió ninguna respuesta de texto.',
                      style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
                    ),
            ),

            // Archivo / Imagen adjunta de procedimiento
            if (p.archivoUrl != null && p.archivoUrl!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
                  color: isDark ? Colors.black26 : Colors.grey.withValues(alpha: 0.05),
                ),
                child: Column(
                  children: [
                    // Cabecera del archivo
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.attachment_rounded, size: 18, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'Evidencia de procedimiento adjunta',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.fullscreen_rounded, size: 16),
                            label: const Text('Ampliar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                            onPressed: () {
                              VisorImagenAdjuntaDialog.mostrar(
                                context,
                                imageUrl: p.archivoUrl!,
                                titulo: 'Pregunta ${widget.index + 1} · Evidencia',
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    // Miniatura interactiva
                    GestureDetector(
                      onTap: () {
                        VisorImagenAdjuntaDialog.mostrar(
                          context,
                          imageUrl: p.archivoUrl!,
                          titulo: 'Pregunta ${widget.index + 1} · Evidencia',
                        );
                      },
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                            child: Image.network(
                              p.archivoUrl!,
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                height: 100,
                                alignment: Alignment.center,
                                child: const Text('Archivo adjunto (PDF o enlace externo)', style: TextStyle(fontSize: 12)),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.6)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.zoom_in_rounded, size: 16, color: Color(0xFFF59E0B)),
                                SizedBox(width: 6),
                                Text(
                                  'Toca para ampliar y rotar',
                                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Criterio de corrección oficial
            if (p.respuestaEsperada != null && p.respuestaEsperada!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Criterio oficial / Respuesta esperada:',
                      style: TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.respuestaEsperada!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Formulario de asignación de puntaje
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFFF59E0B).withValues(alpha: 0.05) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Puntuar respuesta',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFFF59E0B)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 90,
                        child: TextField(
                          controller: _puntosCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Puntos',
                            helperText: 'Máx: ${p.puntosMaximos.toStringAsFixed(0)}',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: (val) {
                            final n = double.tryParse(val);
                            if (n != null) {
                              final bounded = n.clamp(0.0, p.puntosMaximos);
                              widget.onPuntosChanged(bounded);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _feedbackCtrl,
                          decoration: InputDecoration(
                            labelText: 'Retroalimentación',
                            hintText: 'Observaciones...',
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onChanged: widget.onFeedbackChanged,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: widget.guardando ? null : widget.onGuardar,
                        child: widget.guardando
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                            : const Text('Guardar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

