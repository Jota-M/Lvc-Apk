// screens/dashboard/docente/tareas/crear_evaluacion_ia_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/examen_virtual.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/examen_virtual_service.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';

class CrearEvaluacionIaScreen extends ConsumerStatefulWidget {
  const CrearEvaluacionIaScreen({
    super.key,
    required this.materia,
    this.evaluacionExistente,
    this.dimensionInicial,
    this.bloquearDimension = false,
  });

  final MateriaDocenteNotas materia;
  final Evaluacion? evaluacionExistente;
  final CodigoDimension? dimensionInicial;
  final bool bloquearDimension;

  @override
  ConsumerState<CrearEvaluacionIaScreen> createState() => _CrearEvaluacionIaScreenState();
}

class _CrearEvaluacionIaScreenState extends ConsumerState<CrearEvaluacionIaScreen> {
  final _formKey = GlobalKey<FormState>();

  // Datos base
  late TextEditingController _nombreCtrl;
  late TextEditingController _descripcionCtrl;
  late TextEditingController _puntajeMaxCtrl;
  late TextEditingController _duracionMinCtrl;

  CodigoDimension _dimension = CodigoDimension.sab;
  TipoEvaluacion _tipoEvaluacion = TipoEvaluacion.examen;
  int? _temaId;
  DateTime? _fechaLimite;
  TimeOfDay? _horaLimite;
  int _intentos = 1;
  bool _ordenAleatorio = false;

  // Estado IA
  String _dificultad = 'medio';
  int _cantOpcionMultiple = 4;
  int _cantVerdaderoFalso = 2;
  int _cantDesarrollo = 1;
  final _contenidoExtraCtrl = TextEditingController();
  bool _generandoIa = false;
  bool _guardando = false;

  // Lista de preguntas
  List<PreguntaExamen> _preguntas = [];

  static const List<CodigoDimension> _dimensionesVirtuales = [
    CodigoDimension.sab,
    CodigoDimension.hac,
  ];

  bool get _esModoAutoevaluacion =>
      widget.dimensionInicial == CodigoDimension.aut ||
      widget.evaluacionExistente?.dimensionCodigo == CodigoDimension.aut;

  bool get _dimensionBloqueada =>
      widget.bloquearDimension || _esModoAutoevaluacion;

  List<CodigoDimension> get _dimensionesDisponibles => _esModoAutoevaluacion
      ? const [CodigoDimension.aut]
      : _dimensionesVirtuales;

  String _labelDimensionIa(CodigoDimension dim) {
    switch (dim) {
      case CodigoDimension.sab:
        return 'SABER (40%) - Teoría';
      case CodigoDimension.hac:
        return 'HACER (45%) - Práctica';
      case CodigoDimension.ser:
        return 'SER (10%) - Valores';
      case CodigoDimension.aut:
        return 'AUTO (5%) - Autoevaluación';
    }
  }

  @override
  void initState() {
    super.initState();
    final ev = widget.evaluacionExistente;
    _nombreCtrl = TextEditingController(text: ev?.nombre ?? 'Evaluación Virtual');
    _descripcionCtrl = TextEditingController(text: ev?.descripcion ?? '');
    _puntajeMaxCtrl = TextEditingController(text: (ev?.puntajeMaximo ?? 100).toStringAsFixed(0));
    _duracionMinCtrl = TextEditingController(text: '45');
    _temaId = ev?.temaId;

    if (_esModoAutoevaluacion) {
      _dimension = CodigoDimension.aut;
      if (ev == null) {
        _nombreCtrl.text = 'Autoevaluación Trimestral';
        _contenidoExtraCtrl.text =
            'Preguntas reflexivas sobre responsabilidad, puntualidad en tareas, atención en clase, respeto a compañeros y compromiso de superación.';
        _dificultad = 'fácil';
        _cantOpcionMultiple = 4;
        _cantVerdaderoFalso = 1;
        _cantDesarrollo = 1;
      }
    } else if (ev?.dimensionCodigo != null &&
        _dimensionesVirtuales.contains(ev!.dimensionCodigo)) {
      _dimension = ev.dimensionCodigo!;
    } else if (widget.dimensionInicial != null &&
        _dimensionesVirtuales.contains(widget.dimensionInicial)) {
      _dimension = widget.dimensionInicial!;
    } else {
      _dimension = CodigoDimension.sab;
    }

    final permitidos = dimensionesConfig[_dimension]?.tiposPermitidos ?? [];
    if (ev?.tipo != null && permitidos.contains(ev!.tipo)) {
      _tipoEvaluacion = ev.tipo!;
    } else if (permitidos.isNotEmpty) {
      _tipoEvaluacion = permitidos.first;
    }

    _fechaLimite = DateTime.now().add(const Duration(days: 3));
    _horaLimite = const TimeOfDay(hour: 23, minute: 59);

    if (ev != null) {
      _cargarPreguntasExistentes(ev.id);
    }
  }

  Future<void> _cargarPreguntasExistentes(int evaluacionId) async {
    try {
      final cargadas = await ExamenVirtualService.listarPreguntas(evaluacionId);
      if (mounted && cargadas.isNotEmpty) {
        setState(() => _preguntas = cargadas);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _descripcionCtrl.dispose();
    _puntajeMaxCtrl.dispose();
    _duracionMinCtrl.dispose();
    _contenidoExtraCtrl.dispose();
    super.dispose();
  }

  // ── Generación con Gemini IA ─────────────────────────────────────────────
  Future<void> _generarConGemini() async {
    final temaTitulo = _nombreCtrl.text.trim().isNotEmpty
        ? _nombreCtrl.text.trim()
        : widget.materia.materiaNombre;

    setState(() => _generandoIa = true);

    try {
      final params = GenerarExamenIAParams(
        temaId: _temaId,
        temaTitulo: temaTitulo,
        contenidoPersonalizado: _contenidoExtraCtrl.text.trim(),
        nivelDificultad: _dificultad,
        cantidadOpcionMultiple: _cantOpcionMultiple,
        cantidadVerdaderoFalso: _cantVerdaderoFalso,
        cantidadDesarrollo: _cantDesarrollo,
      );

      List<PreguntaExamen> resultado;
      if (widget.evaluacionExistente != null) {
        resultado = await ExamenVirtualService.generarIA(widget.evaluacionExistente!.id, params);
      } else {
        resultado = await ExamenVirtualService.generarIADirecto(params);
      }

      if (!mounted) return;

      setState(() {
        _preguntas = resultado;
      });
      _balancearPuntajes();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('¡Se generaron ${_preguntas.length} preguntas con Gemini IA! ✨'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al conectar con Gemini: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _generandoIa = false);
    }
  }

  // ── Balanceo de Puntajes ──────────────────────────────────────────────────
  void _balancearPuntajes() {
    if (_preguntas.isEmpty) return;
    final total = double.tryParse(_puntajeMaxCtrl.text) ?? 100;
    final base = (total / _preguntas.length).floorToDouble();
    final resto = total - (base * _preguntas.length);

    setState(() {
      for (var i = 0; i < _preguntas.length; i++) {
        _preguntas[i].puntos = (i == 0) ? (base + resto) : base;
      }
    });
  }

  double get _sumaPuntos => _preguntas.fold(0, (s, p) => s + p.puntos);

  // ── Agregar pregunta manual ──────────────────────────────────────────────
  void _agregarPregunta(TipoPreguntaExamen tipo) {
    setState(() {
      final nuevoId = -(_preguntas.length + 1);
      final orden = _preguntas.length + 1;
      if (tipo == TipoPreguntaExamen.opcionMultiple) {
        _preguntas.add(
          PreguntaExamen(
            id: nuevoId,
            tipo: tipo,
            pregunta: 'Nueva pregunta de opción múltiple',
            opciones: ['Opción 1', 'Opción 2', 'Opción 3', 'Opción 4'],
            respuestaCorrecta: 0,
            puntos: 10,
            orden: orden,
          ),
        );
      } else if (tipo == TipoPreguntaExamen.verdaderoFalso) {
        _preguntas.add(
          PreguntaExamen(
            id: nuevoId,
            tipo: tipo,
            pregunta: 'Nueva afirmación de verdadero o falso',
            opciones: ['Verdadero', 'Falso'],
            respuestaCorrecta: 0,
            puntos: 10,
            orden: orden,
          ),
        );
      } else {
        _preguntas.add(
          PreguntaExamen(
            id: nuevoId,
            tipo: tipo,
            pregunta: 'Nueva pregunta de desarrollo',
            opciones: const [],
            respuestaEsperada: 'Criterios de respuesta esperada...',
            puntos: 20,
            orden: orden,
          ),
        );
      }
    });
    _balancearPuntajes();
  }

  // ── Guardar y Publicar Evaluación Virtual ─────────────────────────────────
  Future<void> _guardarYPublicar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_preguntas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes generar o añadir al menos una pregunta al examen.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    try {
      // 1. Obtener dimensión ID
      final dimensiones = await ref.read(dimensionesProvider.future);
      final dimObj = dimensiones.firstWhere(
        (d) => d.codigo == _dimension,
        orElse: () => dimensiones.first,
      );

      final totalPuntos = double.tryParse(_puntajeMaxCtrl.text) ?? 100;
      final duracionMin = int.tryParse(_duracionMinCtrl.text) ?? 45;

      String? fechaLimIso;
      if (_fechaLimite != null) {
        final d = _fechaLimite!;
        final h = _horaLimite?.hour ?? 23;
        final m = _horaLimite?.minute ?? 59;
        fechaLimIso =
            '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} ${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:00';
      }

      int evId;

      if (widget.evaluacionExistente != null) {
        evId = widget.evaluacionExistente!.id;
        await NotasDocenteService.actualizarEvaluacion(evId, {
          'nombre': _nombreCtrl.text.trim(),
          'descripcion': _descripcionCtrl.text.trim(),
          'puntaje_maximo': totalPuntos,
          'fecha_limite': fechaLimIso,
          'tipo': _tipoEvaluacion.valor,
          'visible_para_padres': true,
        });
      } else {
        final nuevaEv = await NotasDocenteService.crearEvaluacion(
          asignacionDocenteId: widget.materia.asignacionId,
          dimensionEvaluacionId: dimObj.id,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId ?? 1,
          nombre: _nombreCtrl.text.trim(),
          tipo: _tipoEvaluacion,
          descripcion: _descripcionCtrl.text.trim(),
          fechaLimite: fechaLimIso,
          temaId: _temaId,
          puntajeMaximo: totalPuntos,
          visibleParaPadres: true,
        );
        evId = nuevaEv.id;
      }

      // 2. Guardar banco de preguntas
      await ExamenVirtualService.guardarPreguntas(evId, _preguntas);

      // 3. Activar y publicar modalidad virtual
      await ExamenVirtualService.publicarVirtual(
        evId,
        ConfiguracionExamen(
          duracionMinutos: duracionMin,
          fechaHoraInicio: DateTime.now().toIso8601String().substring(0, 19).replaceAll('T', ' '),
          fechaHoraFin: fechaLimIso,
          intentosPermitidos: _intentos,
          ordenAleatorio: _ordenAleatorio,
        ),
      );

      // Invalidar providers
      ref.invalidate(evaluacionesProvider((
        asignacionId: widget.materia.asignacionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId,
      )));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('¡Evaluación Virtual "${_nombreCtrl.text.trim()}" publicada con éxito!'),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar evaluación virtual: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onPrimary = isDark ? const Color(0xFF141414) : Colors.white;

    final temarioAsync = ref.watch(temarioProvider(widget.materia.gradoMateriaId));

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Evaluación Virtual con IA',
                subtitulo:
                    '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                trailingIcon: Icons.auto_awesome_rounded,
              ),
              Expanded(
                child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
          children: [
            // ── Banner Gemini IA ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF2E1065), Color(0xFF3B0764)]
                      : const [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 28),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Asistente de IA Gemini',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Crea cuestionarios interactivos en segundos con preguntas y respuestas calibradas a tu tema.',
                          style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── Sección 1: Datos Generales de la Evaluación ───────────────
            Text('1. Datos de la Evaluación', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: primary)),
            const SizedBox(height: 10),

            TextFormField(
              controller: _nombreCtrl,
              decoration: InputDecoration(
                labelText: 'Título del Cuestionario / Examen *',
                hintText: 'Ej: Evaluación Diagnóstica de Ciencias',
                prefixIcon: const Icon(Icons.title_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa un título' : null,
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _descripcionCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Instrucciones para los estudiantes (opcional)',
                hintText: 'Ej: Tienes 45 minutos para resolver todas las preguntas...',
                prefixIcon: const Icon(Icons.description_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            // Dimensión y Tipo de Calificación
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<CodigoDimension>(
                    key: const ValueKey('ia_dimension_dropdown'),
                    isExpanded: true,
                    initialValue: _dimension,
                    decoration: InputDecoration(
                      labelText: 'Dimensión *',
                      suffixIcon: _dimensionBloqueada
                          ? const Icon(Icons.lock_outline_rounded, size: 16)
                          : null,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                    items: _dimensionesDisponibles
                        .map(
                          (dim) => DropdownMenuItem(
                            value: dim,
                            child: Text(
                              _labelDimensionIa(dim),
                              style: const TextStyle(fontSize: 12.5),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _dimensionBloqueada
                        ? null
                        : (val) {
                            if (val != null) {
                              setState(() {
                                _dimension = val;
                                final permitidos = dimensionesConfig[val]?.tiposPermitidos ?? [];
                                if (permitidos.isNotEmpty && !permitidos.contains(_tipoEvaluacion)) {
                                  _tipoEvaluacion = permitidos.first;
                                }
                                if (val == CodigoDimension.aut) {
                                  if (_nombreCtrl.text.isEmpty || _nombreCtrl.text == 'Evaluación Virtual') {
                                    _nombreCtrl.text = 'Autoevaluación Trimestral';
                                  }
                                  if (_contenidoExtraCtrl.text.isEmpty) {
                                    _contenidoExtraCtrl.text =
                                        'Preguntas reflexivas sobre responsabilidad, puntualidad en tareas, atención en clase, respeto a compañeros y compromiso de superación.';
                                  }
                                  _dificultad = 'fácil';
                                }
                              });
                            }
                          },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<TipoEvaluacion>(
                    isExpanded: true,
                    key: ValueKey(_dimension),
                    initialValue: _tipoEvaluacion,
                    decoration: InputDecoration(
                      labelText: 'Tipo *',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                    items: (dimensionesConfig[_dimension]?.tiposPermitidos ?? [TipoEvaluacion.examen, TipoEvaluacion.practica])
                        .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(
                                t.label,
                                style: const TextStyle(fontSize: 12.5),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _tipoEvaluacion = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Selector de tema del temario
            temarioAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => const SizedBox.shrink(),
              data: (temas) {
                if (temas.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<int?>(
                    isExpanded: true,
                    initialValue: _temaId,
                    decoration: InputDecoration(
                      labelText: 'Vincular a Unidad / Tema del Temario',
                      prefixIcon: const Icon(Icons.menu_book_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text(
                          'Sin tema específico',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      ...temas.map(
                        (t) => DropdownMenuItem(
                          value: t.temaId,
                          child: Text(
                            'U${t.numeroUnidad}: ${t.temaTitulo}',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) {
                      setState(() => _temaId = v);
                      if (v != null) {
                        final encontrado = temas.firstWhere((t) => t.temaId == v, orElse: () => temas.first);
                        if (_nombreCtrl.text == 'Evaluación Virtual') {
                          _nombreCtrl.text = 'Cuestionario: ${encontrado.temaTitulo}';
                        }
                      }
                    },
                  ),
                );
              },
            ),

            // ── Sección 2: Configuración del Asistente Gemini IA ──────────
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: isDark ? const Color(0xFF1E1E24) : const Color(0xFFF5F3FF),
                border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_rounded, color: Color(0xFF7C3AED), size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Generador Inteligente de Preguntas',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                      ),
                      const Spacer(),
                      Chip(
                        label: const Text('Gemini 2.0', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        backgroundColor: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                        labelStyle: const TextStyle(color: Color(0xFF7C3AED)),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Nivel de dificultad
                  const Text('Nivel de dificultad:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _buildDificultadChip('Fácil', 'facil', Colors.green),
                      const SizedBox(width: 8),
                      _buildDificultadChip('Medio', 'medio', Colors.orange),
                      const SizedBox(width: 8),
                      _buildDificultadChip('Difícil', 'dificil', Colors.red),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Cantidades por tipo de pregunta
                  const Text('Composición del cuestionario:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildContadorPreguntas('Opción Múlt.', _cantOpcionMultiple, (v) => setState(() => _cantOpcionMultiple = v)),
                      const SizedBox(width: 8),
                      _buildContadorPreguntas('V / F', _cantVerdaderoFalso, (v) => setState(() => _cantVerdaderoFalso = v)),
                      const SizedBox(width: 8),
                      _buildContadorPreguntas('Desarrollo', _cantDesarrollo, (v) => setState(() => _cantDesarrollo = v)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextFormField(
                    controller: _contenidoExtraCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Contenido base o indicaciones para la IA (opcional)',
                      hintText: 'Ej: Enfocarse en ejemplos prácticos de la vida cotidiana...',
                      filled: true,
                      fillColor: isDark ? Colors.black26 : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 14),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C3AED),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                      onPressed: _generandoIa ? null : _generarConGemini,
                      icon: _generandoIa
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        _generandoIa ? 'Gemini está generando preguntas...' : 'Generar Preguntas con Gemini IA ✨',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Sección 3: Banco y Editor de Preguntas ────────────────────
            Row(
              children: [
                Text('2. Banco de Preguntas (${_preguntas.length})', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: primary)),
                const Spacer(),
                if (_preguntas.isNotEmpty)
                  TextButton.icon(
                    style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                    onPressed: _balancearPuntajes,
                    icon: const Icon(Icons.balance_rounded, size: 16),
                    label: const Text('Balancear a 100 pts', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // Suma total de puntos
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _sumaPuntos == (double.tryParse(_puntajeMaxCtrl.text) ?? 100)
                    ? const Color(0xFF16A34A).withValues(alpha: 0.1)
                    : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _sumaPuntos == (double.tryParse(_puntajeMaxCtrl.text) ?? 100)
                      ? const Color(0xFF16A34A).withValues(alpha: 0.3)
                      : Colors.orange.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _sumaPuntos == (double.tryParse(_puntajeMaxCtrl.text) ?? 100)
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                    color: _sumaPuntos == (double.tryParse(_puntajeMaxCtrl.text) ?? 100)
                        ? const Color(0xFF16A34A)
                        : Colors.orange.shade800,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Suma actual: ${_sumaPuntos.toStringAsFixed(0)} / ${_puntajeMaxCtrl.text} puntos',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                      color: _sumaPuntos == (double.tryParse(_puntajeMaxCtrl.text) ?? 100)
                          ? const Color(0xFF16A34A)
                          : Colors.orange.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (_preguntas.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                  color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.grey.shade50,
                ),
                child: const Column(
                  children: [
                    Icon(Icons.quiz_outlined, size: 40, color: Colors.grey),
                    SizedBox(height: 10),
                    Text(
                      'No hay preguntas configuradas todavía',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Haz clic en "Generar Preguntas con Gemini IA ✨" arriba o añade preguntas manualmente con los botones inferiores.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ...List.generate(_preguntas.length, (idx) {
                return _buildPreguntaCard(_preguntas[idx], idx);
              }),

            const SizedBox(height: 10),

            // Botones para agregar preguntas manualmente
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFF3B82F6)),
                    ),
                    onPressed: () => _agregarPregunta(TipoPreguntaExamen.opcionMultiple),
                    icon: const Icon(Icons.add_rounded, size: 16, color: Color(0xFF3B82F6)),
                    label: const Text('+ Opción Múlt.', style: TextStyle(fontSize: 11.5, color: Color(0xFF3B82F6), fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFF10B981)),
                    ),
                    onPressed: () => _agregarPregunta(TipoPreguntaExamen.verdaderoFalso),
                    icon: const Icon(Icons.add_rounded, size: 16, color: Color(0xFF10B981)),
                    label: const Text('+ V / F', style: TextStyle(fontSize: 11.5, color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      side: const BorderSide(color: Color(0xFFF59E0B)),
                    ),
                    onPressed: () => _agregarPregunta(TipoPreguntaExamen.desarrollo),
                    icon: const Icon(Icons.add_rounded, size: 16, color: Color(0xFFF59E0B)),
                    label: const Text('+ Desarrollo', style: TextStyle(fontSize: 11.5, color: Color(0xFFF59E0B), fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Sección 4: Configuración de Examen Virtual ────────────────
            Text('3. Parámetros del Examen Virtual', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: primary)),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _duracionMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Duración (minutos)',
                      prefixIcon: const Icon(Icons.timer_outlined),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _intentos,
                    decoration: InputDecoration(
                      labelText: 'Intentos permitidos',
                      prefixIcon: const Icon(Icons.repeat_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1 intento')),
                      DropdownMenuItem(value: 2, child: Text('2 intentos')),
                      DropdownMenuItem(value: 3, child: Text('3 intentos')),
                    ],
                    onChanged: (v) => setState(() => _intentos = v ?? 1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Fecha y hora de cierre
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final fecha = await showDatePicker(
                        context: context,
                        initialDate: _fechaLimite ?? DateTime.now().add(const Duration(days: 3)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (fecha != null) setState(() => _fechaLimite = fecha);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 18, color: primary),
                          const SizedBox(width: 8),
                          Text(
                            _fechaLimite != null
                                ? '${_fechaLimite!.day}/${_fechaLimite!.month}/${_fechaLimite!.year}'
                                : 'Fecha límite',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: _horaLimite ?? const TimeOfDay(hour: 23, minute: 59),
                      );
                      if (hora != null) setState(() => _horaLimite = hora);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 18, color: primary),
                          const SizedBox(width: 8),
                          Text(
                            _horaLimite != null ? _horaLimite!.format(context) : 'Hora límite',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              title: const Text('Orden aleatorio de preguntas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              subtitle: const Text('Presenta las preguntas en orden distinto a cada estudiante.', style: TextStyle(fontSize: 11, color: Colors.grey)),
              value: _ordenAleatorio,
              activeThumbColor: primary,
              onChanged: (v) => setState(() => _ordenAleatorio = v),
            ),
            const SizedBox(height: 24),

            // ── Botón Guardar y Publicar ──────────────────────────────────
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                onPressed: _guardando ? null : _guardarYPublicar,
                icon: _guardando
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: onPrimary, strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_rounded),
                label: Text(
                  _guardando ? 'Guardando evaluación...' : 'Publicar Evaluación Virtual',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Widgets auxiliares ────────────────────────────────────────────────────

  Widget _buildDificultadChip(String label, String valor, Color color) {
    final activo = _dificultad == valor;
    return ChoiceChip(
      label: Text(label),
      selected: activo,
      selectedColor: color.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: activo ? color : Colors.grey,
      ),
      side: BorderSide(color: activo ? color : Colors.grey.withValues(alpha: 0.3)),
      onSelected: (_) => setState(() => _dificultad = valor),
    );
  }

  Widget _buildContadorPreguntas(String label, int valor, ValueChanged<int> onChanged) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.grey, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                InkWell(
                  onTap: valor > 0 ? () => onChanged(valor - 1) : null,
                  child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.remove, size: 14)),
                ),
                Text('$valor', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                InkWell(
                  onTap: () => onChanged(valor + 1),
                  child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.add, size: 14)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreguntaCard(PreguntaExamen p, int idx) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colorTipo = Color(p.tipo.colorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorTipo.withValues(alpha: 0.3)),
        color: isDark ? theme.colorScheme.surface : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de la tarjeta
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: colorTipo.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorTipo,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'P${idx + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  p.tipo.label,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: colorTipo),
                ),
                if (p.generadoPorIa) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.auto_awesome_rounded, size: 13, color: Color(0xFF7C3AED)),
                ],
                const Spacer(),
                // Puntos de la pregunta
                SizedBox(
                  width: 65,
                  height: 32,
                  child: TextFormField(
                    initialValue: p.puntos.toStringAsFixed(0),
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      suffixText: 'pts',
                      suffixStyle: const TextStyle(fontSize: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onChanged: (v) {
                      final n = double.tryParse(v);
                      if (n != null) setState(() => p.puntos = n);
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Colors.red),
                  onPressed: () {
                    setState(() => _preguntas.removeAt(idx));
                    _balancearPuntajes();
                  },
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Enunciado
                TextFormField(
                  initialValue: p.pregunta,
                  maxLines: null,
                  decoration: InputDecoration(
                    labelText: 'Enunciado de la pregunta',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onChanged: (v) => p.pregunta = v,
                ),
                const SizedBox(height: 12),

                // Contenido según tipo
                if (p.tipo == TipoPreguntaExamen.opcionMultiple) ...[
                  const Text('Opciones (selecciona la correcta):', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 6),
                  ...List.generate(p.opciones.length, (optIdx) {
                    final esCorrecta = p.respuestaCorrecta == optIdx;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Radio<int>(
                            value: optIdx,
                            groupValue: p.respuestaCorrecta,
                            activeColor: const Color(0xFF16A34A),
                            onChanged: (v) => setState(() => p.respuestaCorrecta = v),
                          ),
                          Expanded(
                            child: TextFormField(
                              initialValue: p.opciones[optIdx],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: esCorrecta ? FontWeight.bold : FontWeight.normal,
                                color: esCorrecta ? const Color(0xFF16A34A) : null,
                              ),
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onChanged: (v) => p.opciones[optIdx] = v,
                            ),
                          ),
                          if (p.opciones.length > 2)
                            IconButton(
                              icon: const Icon(Icons.close_rounded, size: 16, color: Colors.grey),
                              onPressed: () {
                                setState(() {
                                  p.opciones.removeAt(optIdx);
                                  if (p.respuestaCorrecta == optIdx) {
                                    p.respuestaCorrecta = 0;
                                  } else if ((p.respuestaCorrecta ?? 0) > optIdx) {
                                    p.respuestaCorrecta = p.respuestaCorrecta! - 1;
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    );
                  }),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        p.opciones.add('Nueva opción ${p.opciones.length + 1}');
                      });
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Agregar opción', style: TextStyle(fontSize: 12)),
                  ),
                ] else if (p.tipo == TipoPreguntaExamen.verdaderoFalso) ...[
                  const Text('Respuesta correcta:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Verdadero'),
                          selected: p.respuestaCorrecta == 0,
                          selectedColor: const Color(0xFF10B981).withValues(alpha: 0.2),
                          labelStyle: TextStyle(
                            color: p.respuestaCorrecta == 0 ? const Color(0xFF10B981) : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => p.respuestaCorrecta = 0),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Falso'),
                          selected: p.respuestaCorrecta == 1,
                          selectedColor: const Color(0xFFDC2626).withValues(alpha: 0.2),
                          labelStyle: TextStyle(
                            color: p.respuestaCorrecta == 1 ? const Color(0xFFDC2626) : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (_) => setState(() => p.respuestaCorrecta = 1),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  TextFormField(
                    initialValue: p.respuestaEsperada,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Criterio / Respuesta esperada para calificar',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onChanged: (v) => p.respuestaEsperada = v,
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Requiere archivo adjunto del estudiante', style: TextStyle(fontSize: 12.5)),
                    value: p.requiereArchivo,
                    activeThumbColor: colorTipo,
                    onChanged: (v) => setState(() => p.requiereArchivo = v),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
