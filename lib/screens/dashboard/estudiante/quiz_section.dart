import 'package:flutter/material.dart';
import '../../../models/quiz.dart';
import '../../../services/estudiante_service.dart';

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
      final resultado = await EstudianteService.quizResponder(widget.temaId, _respuestas);
      if (!mounted) return;
      setState(() {
        _resultadoEnviado = resultado;
        _modoReintento = false;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo enviar el quiz. Probá de nuevo.')),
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
    if (p >= 70) return const Color(0xFF16A34A);
    if (p >= 50) return const Color(0xFFD97706);
    return const Color(0xFFDC2626);
  }

  String _labelPuntaje(double p) {
    if (p >= 70) return '¡Excelente!';
    if (p >= 50) return 'Aprobado';
    return 'Necesita repaso';
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );
    }
    // Sin permiso, sin quiz generado, o error de red: no mostramos nada
    // (el contenido del tema ya se ve bien sin esto).
    if (_error != null || _preguntas.isEmpty) return const SizedBox.shrink();

    final mostrarResultado = _resultadoEnviado != null || (_ultimoIntento != null && !_modoReintento);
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

    return Container(
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expandido = !_expandido),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: _colorQuiz.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(9)),
                    alignment: Alignment.center,
                    child: const Icon(Icons.quiz_outlined, color: _colorQuiz, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Quiz de repaso · ${_preguntas.length} pregunta(s)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                  ),
                  if (mostrarResultado && resultadoAMostrar != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: _colorPuntaje(resultadoAMostrar.puntaje).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${resultadoAMostrar.puntaje.toStringAsFixed(0)}%',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _colorPuntaje(resultadoAMostrar.puntaje)),
                      ),
                    ),
                  Icon(_expandido ? Icons.expand_less : Icons.expand_more, size: 20),
                ],
              ),
            ),
          ),
          if (_expandido)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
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
                onCambiar: (id, valor) => setState(() => _respuestas[id] = valor),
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
    final todoRespondido = preguntas.every((p) => respuestas.containsKey(p.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...preguntas.map((p) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${p.orden}. ${p.pregunta}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              const SizedBox(height: 4),
              ...p.opciones.asMap().entries.map((entry) {
                final idx = entry.key;
                final texto = entry.value;
                return RadioListTile<int>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: idx,
                  groupValue: respuestas[p.id],
                  title: Text(texto, style: const TextStyle(fontSize: 13)),
                  onChanged: (v) => onCambiar(p.id, v!),
                );
              }),
            ],
          ),
        )),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: todoRespondido && !enviando ? onEnviar : null,
            child: enviando
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Enviar respuestas'),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
              const SizedBox(height: 4),
              Text(
                '${resultado.correctas} de ${resultado.total} correctas · ${resultado.puntaje.toStringAsFixed(0)}%',
                style: TextStyle(fontSize: 12.5, color: color),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...resultado.resultados.map((r) {
          final pregunta = preguntas.firstWhere(
                (p) => p.id == r.quizId,
            orElse: () => QuizPregunta(id: r.quizId, temaId: 0, pregunta: '', opciones: const [], orden: 0),
          );
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  r.esCorrecta ? Icons.check_circle : Icons.cancel,
                  size: 18,
                  color: r.esCorrecta ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pregunta.pregunta, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      if (!r.esCorrecta && r.respuestaCorrecta != null && r.respuestaCorrecta! < pregunta.opciones.length) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Correcta: ${pregunta.opciones[r.respuestaCorrecta!]}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.w600),
                        ),
                      ],
                      if (r.explicacion != null && r.explicacion!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(r.explicacion!, style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          onPressed: onReintentar,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}