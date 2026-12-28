import 'package:flutter/material.dart';
import '../../../models/quiz.dart';
import '../../../services/estudiante_service.dart';
import 'widgets/estudiante_module_ui.dart';

const Color _colorQuiz = Color(0xFFA855F7);

class QuizSection extends StatefulWidget {
  const QuizSection({super.key, required this.temaId});
  final int temaId;

  @override
  State<QuizSection> createState() => _QuizSectionState();
}

class _QuizSectionState extends State<QuizSection> {
  bool _cargando = true;
  String? _error;
  List<QuizPregunta> _preguntas = [];
  IntentoQuiz? _ultimoIntento;
  QuizResultado? _resultadoEnviado;
  bool _modoReintento = false;
  bool _expandido = false;
  bool _enviando = false;
  final Map<int, int> _respuestas = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final results = await Future.wait([
        EstudianteService.quizPreguntas(widget.temaId),
        EstudianteService.quizMiResultado(widget.temaId),
      ]);
      if (!mounted) return;
      setState(() {
        _preguntas = results[0] as List<QuizPregunta>;
        _ultimoIntento = results[1] as IntentoQuiz?;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    try {
      final resultado =
          await EstudianteService.quizResponder(widget.temaId, _respuestas);
      if (!mounted) return;
      setState(() {
        _resultadoEnviado = resultado;
        _modoReintento = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo enviar el quiz. Probá de nuevo.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  void _reintentar() {
    setState(() {
      _modoReintento = true;
      _resultadoEnviado = null;
      _respuestas.clear();
    });
  }

  Color _colorPuntaje(double p) {
    if (p >= 70) return const Color(0xFF10B981);
    if (p >= 50) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _labelPuntaje(double p) {
    if (p >= 70) return '¡Excelente!';
    if (p >= 50) return 'Aprobado';
    return 'Necesita repaso';
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    if (_cargando) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
          ),
        ),
      );
    }
    // Sin permiso, sin quiz generado, o error de red: no mostramos nada
    // (el contenido del tema ya se ve bien sin esto).
    if (_error != null || _preguntas.isEmpty) return const SizedBox.shrink();

    final mostrarResultado = _resultadoEnviado != null ||
        (_ultimoIntento != null && !_modoReintento);
    final resultadoAMostrar = _resultadoEnviado ??
        (_ultimoIntento != null
            ? QuizResultado(
                intento: _ultimoIntento!,
                resultados: _ultimoIntento!.respuestas,
                correctas: _ultimoIntento!.correctas,
                total: _ultimoIntento!.totalPreguntas,
                puntaje: _ultimoIntento!.puntaje,
              )
            : null);

    return EstudianteSurfaceCard(
      accentOverride: _colorQuiz,
      borderRadius: 18,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const EstudianteIconBox(
                    icon: Icons.quiz_rounded,
                    color: _colorQuiz,
                    size: 36,
                    iconSize: 19,
                    borderRadius: 10,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quiz de repaso',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: p.titleColor,
                          ),
                        ),
                        Text(
                          '${_preguntas.length} pregunta${_preguntas.length == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 11.8,
                            color: p.subtitleColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (mostrarResultado && resultadoAMostrar != null) ...[
                    EstudianteBadgePill(
                      label:
                          '${resultadoAMostrar.puntaje.toStringAsFixed(0)}%',
                      color: _colorPuntaje(resultadoAMostrar.puntaje),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    _expandido
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 22,
                    color: p.subtitleColor,
                  ),
                ],
              ),
            ),
          ),
          if (_expandido)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              child: mostrarResultado && resultadoAMostrar != null
                  ? _ResultadoView(
                      resultado: resultadoAMostrar,
                      preguntas: _preguntas,
                      label: _labelPuntaje(resultadoAMostrar.puntaje),
                      color: _colorPuntaje(resultadoAMostrar.puntaje),
                      onReintentar: _reintentar,
                    )
                  : _FormularioQuiz(
                      preguntas: _preguntas,
                      respuestas: _respuestas,
                      enviando: _enviando,
                      onCambiar: (id, valor) =>
                          setState(() => _respuestas[id] = valor),
                      onEnviar: _enviar,
                    ),
            ),
        ],
      ),
    );
  }
}

class _FormularioQuiz extends StatelessWidget {
  const _FormularioQuiz({
    required this.preguntas,
    required this.respuestas,
    required this.enviando,
    required this.onCambiar,
    required this.onEnviar,
  });

  final List<QuizPregunta> preguntas;
  final Map<int, int> respuestas;
  final bool enviando;
  final void Function(int preguntaId, int opcionIndex) onCambiar;
  final VoidCallback onEnviar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final todoRespondido = preguntas.every((q) => respuestas.containsKey(q.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...preguntas.map(
          (preg) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${preg.orden}. ${preg.pregunta}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: p.titleColor,
                  ),
                ),
                const SizedBox(height: 4),
                ...preg.opciones.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final texto = entry.value;
                  return RadioListTile<int>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: _colorQuiz,
                    value: idx,
                    groupValue: respuestas[preg.id],
                    title: Text(
                      texto,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.titleColor,
                      ),
                    ),
                    onChanged: (v) => onCambiar(preg.id, v!),
                  );
                }),
              ],
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _colorQuiz,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: todoRespondido && !enviando ? onEnviar : null,
            child: enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Enviar respuestas',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ),
      ],
    );
  }
}

class _ResultadoView extends StatelessWidget {
  const _ResultadoView({
    required this.resultado,
    required this.preguntas,
    required this.label,
    required this.color,
    required this.onReintentar,
  });

  final QuizResultado resultado;
  final List<QuizPregunta> preguntas;
  final String label;
  final Color color;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final labelColor = p.isDark
        ? Color.lerp(color, Colors.white, 0.25)!
        : Color.lerp(color, Colors.black, 0.14)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: p.isDark ? 0.16 : 0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color.withValues(alpha: p.isDark ? 0.34 : 0.24),
            ),
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: labelColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${resultado.correctas} de ${resultado.total} correctas · ${resultado.puntaje.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...resultado.resultados.map((r) {
          final pregunta = preguntas.firstWhere(
            (q) => q.id == r.quizId,
            orElse: () => QuizPregunta(
              id: r.quizId,
              temaId: 0,
              pregunta: '',
              opciones: const [],
              orden: 0,
            ),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  r.esCorrecta
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 18,
                  color: r.esCorrecta
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pregunta.pregunta,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: p.titleColor,
                        ),
                      ),
                      if (!r.esCorrecta &&
                          r.respuestaCorrecta != null &&
                          r.respuestaCorrecta! < pregunta.opciones.length) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Correcta: ${pregunta.opciones[r.respuestaCorrecta!]}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF10B981),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      if (r.explicacion != null &&
                          r.explicacion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          r.explicacion!,
                          style: TextStyle(
                            fontSize: 11.8,
                            color: p.subtitleColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: p.isDark ? p.accent : p.accentDark,
              side: BorderSide(
                color: p.accent.withValues(alpha: p.isDark ? 0.35 : 0.25),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: onReintentar,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text(
              'Reintentar',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
