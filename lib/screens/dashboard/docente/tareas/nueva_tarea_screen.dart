// screens/dashboard/docente/tareas/nueva_tarea_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';
import 'configurar_ser_screen.dart';
import 'crear_evaluacion_ia_screen.dart';

class NuevaTareaScreen extends ConsumerStatefulWidget {
  const NuevaTareaScreen({
    super.key,
    required this.materia,
    this.dimensionInicial,
    this.bloquearDimension = false,
    this.evaluacionExistente,
  });

  final MateriaDocenteNotas materia;
  final CodigoDimension? dimensionInicial;
  final bool bloquearDimension;
  final Evaluacion? evaluacionExistente;

  @override
  ConsumerState<NuevaTareaScreen> createState() => _NuevaTareaScreenState();
}

class _NuevaTareaScreenState extends ConsumerState<NuevaTareaScreen> {
  static const int _maxPreguntasAut = 6;
  static const List<String> _sugerenciasAut = [
    '¿Cumplí puntualmente con mis tareas y prácticas?',
    '¿Participé activamente y con respeto en clase?',
    '¿Trabajé de forma colaborativa con mis compañeros?',
    '¿Qué tema me gustó más y por qué?',
  ];

  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _instruccionesCtrl = TextEditingController();
  final _puntajeCtrl = TextEditingController();
  final List<TextEditingController> _autPreguntaCtrls = [];

  CodigoDimension _dimension = CodigoDimension.hac; // Por defecto HACER para tareas
  final DateTime _fechaAsignacion = DateTime.now();
  DateTime? _fechaLimite;
  TimeOfDay? _horaLimite;
  int? _temaId;
  bool _visibleParaPadres = true; // Por defecto visible para los alumnos y padres
  bool _permiteEntregaArchivo = true; // Práctica entregable por plataforma
  bool _guardando = false;
  bool _puntajeEditado = false;
  File? _fotoAdjunta;

  double _puntajePorDefecto(CodigoDimension dim, [List<DimensionEvaluacion>? dimsList]) {
    final dims = dimsList ?? ref.read(dimensionesProvider).valueOrNull;
    if (dims != null && dims.isNotEmpty) {
      final found = dims.cast<DimensionEvaluacion?>().firstWhere(
        (d) => d?.codigo == dim,
        orElse: () => null,
      );
      if (found != null && found.porcentajePonderacion > 0) {
        return found.porcentajePonderacion.toDouble();
      }
    }
    switch (dim) {
      case CodigoDimension.ser:
        return 10.0;
      case CodigoDimension.aut:
        return 5.0;
      case CodigoDimension.sab:
        return 40.0;
      case CodigoDimension.hac:
        return 45.0;
    }
  }

  bool get _esEdicion => widget.evaluacionExistente != null;

  bool get _esAut => _dimension == CodigoDimension.aut;

  bool get _esSer => _dimension == CodigoDimension.ser;

  bool get _dimensionBloqueada =>
      widget.bloquearDimension ||
      widget.dimensionInicial == CodigoDimension.aut ||
      widget.evaluacionExistente?.dimensionCodigo == CodigoDimension.aut;

  String get _tituloAutPorDefecto =>
      'Autoevaluación · ${widget.materia.trimestreNombre ?? widget.materia.periodoNombre}';

  void _cambiarDimension(CodigoDimension val) {
    setState(() {
      final eraAut = _dimension == CodigoDimension.aut;
      _dimension = val;
      _puntajeEditado = false;
      _puntajeCtrl.text = _puntajePorDefecto(val).toInt().toString();
      if (val == CodigoDimension.aut) {
        if (_tituloCtrl.text.trim().isEmpty) {
          _tituloCtrl.text = _tituloAutPorDefecto;
        }
        _permiteEntregaArchivo = false;
        _visibleParaPadres = true;
        _temaId = null;
        _fotoAdjunta = null;
      } else if (val == CodigoDimension.ser) {
        if (eraAut && _tituloCtrl.text.trim() == _tituloAutPorDefecto) {
          _tituloCtrl.clear();
        }
        _permiteEntregaArchivo = false;
        _temaId = null;
      } else if (eraAut) {
        if (_tituloCtrl.text.trim() == _tituloAutPorDefecto) {
          _tituloCtrl.clear();
        }
        _permiteEntregaArchivo = true;
      }
    });
  }

  String _labelDimension(CodigoDimension dim, List<DimensionEvaluacion>? dims) {
    final pct = _puntajePorDefecto(dim, dims).toInt();
    switch (dim) {
      case CodigoDimension.sab:
        return 'SABER ($pct%) - Teoría';
      case CodigoDimension.hac:
        return 'HACER ($pct%) - Práctica';
      case CodigoDimension.ser:
        return 'SER ($pct%) - Valores';
      case CodigoDimension.aut:
        return 'AUTO ($pct%) - Autoevaluación';
    }
  }

  @override
  void initState() {
    super.initState();
    final existente = widget.evaluacionExistente;
    if (existente != null) {
      _dimension = existente.dimensionCodigo ??
          widget.dimensionInicial ??
          CodigoDimension.hac;
      _tituloCtrl.text = existente.nombre;
      _descripcionCtrl.text = existente.descripcion ?? '';
      _puntajeCtrl.text = existente.puntajeMaximo ==
              existente.puntajeMaximo.roundToDouble()
          ? existente.puntajeMaximo.round().toString()
          : existente.puntajeMaximo.toStringAsFixed(1);
      _puntajeEditado = true;
      _temaId = existente.temaId;
      _visibleParaPadres = existente.visibleParaPadres;
      _permiteEntregaArchivo =
          _esAut ? false : existente.permiteEntregaArchivo;
      _fechaLimite = existente.fechaLimite != null
          ? DateTime.tryParse(existente.fechaLimite!)
          : null;
      _horaLimite = const TimeOfDay(hour: 23, minute: 59);
      if (_esAut) {
        for (final q
            in extraerPreguntasAutoevaluacion(existente.instrucciones)) {
          _autPreguntaCtrls.add(TextEditingController(text: q));
        }
      } else {
        _instruccionesCtrl.text = existente.instrucciones ?? '';
        for (final q in preguntasAutoevaluacion) {
          _autPreguntaCtrls.add(TextEditingController(text: q));
        }
      }
      return;
    }

    for (final q in preguntasAutoevaluacion) {
      _autPreguntaCtrls.add(TextEditingController(text: q));
    }
    if (widget.dimensionInicial != null) {
      _dimension = widget.dimensionInicial!;
    }
    final p = _puntajePorDefecto(_dimension);
    _puntajeCtrl.text = p.toInt().toString();
    if (_esAut) {
      _tituloCtrl.text = _tituloAutPorDefecto;
      _permiteEntregaArchivo = false;
      _visibleParaPadres = true;
    }

    // Por defecto fecha límite en 3 días a las 23:59
    _fechaLimite = DateTime.now().add(const Duration(days: 3));
    _horaLimite = const TimeOfDay(hour: 23, minute: 59);
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descripcionCtrl.dispose();
    _instruccionesCtrl.dispose();
    _puntajeCtrl.dispose();
    for (final ctrl in _autPreguntaCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _agregarPreguntaAut([String texto = '']) {
    if (_autPreguntaCtrls.length >= _maxPreguntasAut) return;
    setState(() => _autPreguntaCtrls.add(TextEditingController(text: texto)));
  }

  void _eliminarPreguntaAut(int index) {
    if (_autPreguntaCtrls.length <= 1) return;
    setState(() {
      final ctrl = _autPreguntaCtrls.removeAt(index);
      ctrl.dispose();
    });
  }

  void _usarSugerenciaAut(String sugerencia) {
    final target = sugerencia.toLowerCase();
    if (_autPreguntaCtrls.any((c) => c.text.trim().toLowerCase() == target)) {
      return;
    }
    final vacioIdx = _autPreguntaCtrls.indexWhere((c) => c.text.trim().isEmpty);
    if (vacioIdx >= 0) {
      setState(() => _autPreguntaCtrls[vacioIdx].text = sugerencia);
    } else {
      _agregarPreguntaAut(sugerencia);
    }
  }

  Future<void> _elegirFoto() async {
    final picker = ImagePicker();
    final imagen = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (imagen != null) {
      setState(() => _fotoAdjunta = File(imagen.path));
    }
  }

  String _fmtFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fmtFechaLegible(DateTime d) {
    const meses = [
      'Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun',
      'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'
    ];
    return '${d.day} de ${meses[d.month - 1]} ${d.year}';
  }

  Future<void> _seleccionarFechaLimite() async {
    final ahora = DateTime.now();
    final pick = await showDatePicker(
      context: context,
      initialDate: _fechaLimite ?? ahora.add(const Duration(days: 2)),
      firstDate: ahora,
      lastDate: ahora.add(const Duration(days: 180)),
      helpText: 'Fecha límite de entrega',
    );
    if (pick != null) {
      setState(() => _fechaLimite = pick);
    }
  }

  Future<void> _seleccionarHoraLimite() async {
    final pick = await showTimePicker(
      context: context,
      initialTime: _horaLimite ?? const TimeOfDay(hour: 23, minute: 59),
      helpText: 'Hora límite de entrega',
    );
    if (pick != null) {
      setState(() => _horaLimite = pick);
    }
  }

  Future<void> _guardar() async {
    if (widget.materia.periodoEvaluacionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay un trimestre activo para esta materia.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final dimensiones = ref.read(dimensionesProvider).valueOrNull;
    if (dimensiones == null || dimensiones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cargando dimensiones del sistema. Por favor reintentá.')),
      );
      return;
    }

    if (_permiteEntregaArchivo && _fechaLimite == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Para tareas entregables por plataforma debes definir una fecha límite.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final dimensionMatch = dimensiones.where((d) => d.codigo == _dimension);
    final dimensionId = dimensionMatch.isNotEmpty ? dimensionMatch.first.id : dimensiones.first.id;

    List<String> preguntasAut = const [];
    if (_esAut) {
      preguntasAut = _autPreguntaCtrls
          .map((c) => c.text.trim())
          .where((t) => t.isNotEmpty)
          .toList();
      if (preguntasAut.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agrega al menos una pregunta de autoevaluación.'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _guardando = true);

    try {
      final puntaje = _esAut
          ? _puntajePorDefecto(CodigoDimension.aut)
          : (double.tryParse(_puntajeCtrl.text.trim()) ?? 100);
      final fechaLimiteStr = _fechaLimite != null ? _fmtFecha(_fechaLimite!) : null;
      final descripcionFinal = _esAut
          ? (_descripcionCtrl.text.trim().isEmpty
              ? 'Autoevaluación del estudiante (5% de la nota trimestral)'
              : _descripcionCtrl.text.trim())
          : (_descripcionCtrl.text.trim().isEmpty
              ? null
              : _descripcionCtrl.text.trim());
      final instruccionesFinal = _esAut
          ? codificarPreguntasAutoevaluacion(preguntasAut)
          : (_instruccionesCtrl.text.trim().isEmpty
              ? null
              : _instruccionesCtrl.text.trim());

      final Evaluacion ev;
      if (_esEdicion) {
        ev = await NotasDocenteService.actualizarEvaluacion(
          widget.evaluacionExistente!.id,
          {
            'dimension_evaluacion_id': dimensionId,
            'nombre': _tituloCtrl.text.trim(),
            'descripcion': descripcionFinal,
            'instrucciones': instruccionesFinal,
            'fecha_limite': fechaLimiteStr,
            'tema_id': _esAut ? null : _temaId,
            'puntaje_maximo': puntaje,
            'visible_para_padres': _visibleParaPadres,
            'permite_entrega_archivo': _esAut ? false : _permiteEntregaArchivo,
          },
        );
      } else {
        ev = await NotasDocenteService.crearEvaluacion(
          asignacionDocenteId: widget.materia.asignacionId,
          dimensionEvaluacionId: dimensionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId!,
          nombre: _tituloCtrl.text.trim(),
          tipo: TipoEvaluacion.tarea, // Especializado como Tarea
          descripcion: descripcionFinal,
          instrucciones: instruccionesFinal,
          fecha: _fmtFecha(_fechaAsignacion),
          fechaLimite: fechaLimiteStr,
          temaId: _esAut ? null : _temaId,
          puntajeMaximo: puntaje,
          pesoEnDimension: 1,
          visibleParaPadres: _visibleParaPadres,
          permiteEntregaArchivo: _esAut ? false : _permiteEntregaArchivo,
        );
      }

      if (!_esAut && _fotoAdjunta != null) {
        try {
          await NotasDocenteService.subirFoto(ev.id, _fotoAdjunta!);
        } catch (errFoto) {
          debugPrint('Advertencia al subir foto adjunta: $errFoto');
        }
      }

      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      if (_esEdicion) {
        ref.invalidate(calificacionesEvaluacionProvider(ev.id));
      }
      ref.invalidate(misMateriasNotasProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _esEdicion
                        ? '¡Cambios guardados en "${ev.nombre}"!'
                        : '¡Tarea "${ev.nombre}" asignada con éxito!',
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _esEdicion
                  ? 'Error al guardar cambios: $e'
                  : 'Error al asignar tarea: $e',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);
    final temarioAsync = ref.watch(temarioProvider(widget.materia.gradoMateriaId));
    final dimensionesAsync = ref.watch(dimensionesProvider);
    final dims = dimensionesAsync.valueOrNull;

    // Sincronizar automáticamente el puntaje con la BD cuando termine de cargar
    ref.listen(dimensionesProvider, (prev, next) {
      next.whenData((dims) {
        if (!_puntajeEditado) {
          final p = _puntajePorDefecto(_dimension, dims);
          _puntajeCtrl.text = p.toInt().toString();
        }
      });
    });

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: _esEdicion
                    ? (_esAut ? 'Editar Autoevaluación' : 'Editar Tarea')
                    : 'Nueva Tarea',
                subtitulo:
                    '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                trailingIcon: _esEdicion
                    ? Icons.edit_note_rounded
                    : Icons.add_task_rounded,
              ),
              Expanded(
                child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Banner explicativo
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: isDark ? 0.35 : 0.25)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.25 : 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.assignment_rounded, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Asignación de Tarea Escolar',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Publica la consigna, adjunta material de apoyo y establece la fecha límite para estudiantes y padres.',
                          style: TextStyle(fontSize: 11.5, color: isDark ? Colors.white70 : Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Sugerencia para Cuestionario Virtual con IA
            if (!_esEdicion && !_esAut && !_esSer) ...[
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  final dimVirtual = (_dimension == CodigoDimension.sab ||
                          _dimension == CodigoDimension.hac)
                      ? _dimension
                      : CodigoDimension.sab;
                  final creada = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CrearEvaluacionIaScreen(
                        materia: widget.materia,
                        dimensionInicial: dimVirtual,
                      ),
                    ),
                  );
                  if (creada == true && context.mounted) {
                    Navigator.pop(context, true);
                  }
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: accent.withValues(alpha: 0.08),
                    border: Border.all(color: accent.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: accent, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '¿Prefieres un Cuestionario Virtual con IA?',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Genera preguntas interactivas y autocorregibles con Gemini.',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: accent,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Título
            TextFormField(
              controller: _tituloCtrl,
              decoration: InputDecoration(
                labelText: 'Título o Asunto de la Tarea *',
                hintText: 'Ej: Práctica de Ecuaciones Cuadráticas',
                prefixIcon: const Icon(Icons.title_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa el título de la tarea' : null,
            ),
            const SizedBox(height: 16),

            // Dimensión
            DropdownButtonFormField<CodigoDimension>(
              key: const ValueKey('nueva_tarea_dimension_dropdown'),
              isExpanded: true,
              initialValue: _dimension,
              decoration: InputDecoration(
                labelText: 'Dimensión *',
                prefixIcon: Icon(
                  Icons.category_rounded,
                  color: Color(dimensionesConfig[_dimension]!.colorHex),
                ),
                suffixIcon: _dimensionBloqueada
                    ? const Icon(Icons.lock_outline_rounded, size: 18)
                    : null,
                helperText: _dimensionBloqueada
                    ? 'Dimensión fijada para esta autoevaluación'
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: [
                CodigoDimension.sab,
                CodigoDimension.hac,
                CodigoDimension.ser,
                CodigoDimension.aut,
              ].map((dim) {
                final color = Color(dimensionesConfig[dim]!.colorHex);
                return DropdownMenuItem<CodigoDimension>(
                  value: dim,
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _labelDimension(dim, dims),
                          style: const TextStyle(fontSize: 13.5),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: _dimensionBloqueada
                  ? null
                  : (val) {
                      if (val != null) _cambiarDimension(val);
                    },
            ),
            const SizedBox(height: 14),

            if (!_esEdicion && _esSer) ...[
              Builder(
                builder: (context) {
                  final serColor = Color(
                    dimensionesConfig[CodigoDimension.ser]!.colorHex,
                  );
                  return InkWell(
                    key: const ValueKey('nueva_tarea_ser_shortcut'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final cambio = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ConfigurarSerScreen(materia: widget.materia),
                        ),
                      );
                      if (cambio == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: serColor.withValues(alpha: isDark ? 0.12 : 0.08),
                        border: Border.all(
                          color: serColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: serColor,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '¿Evaluar varios aspectos del SER juntos?',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: serColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Crea Puntualidad, Respeto y Responsabilidad y califícalos en una sola planilla.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: serColor,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],

            if (_esAut) ...[
              Builder(
                builder: (context) {
                  final autColor = Color(
                    dimensionesConfig[CodigoDimension.aut]!.colorHex,
                  );
                  final usadas = _autPreguntaCtrls
                      .map((c) => c.text.trim().toLowerCase())
                      .toSet();
                  final puedeAgregar =
                      _autPreguntaCtrls.length < _maxPreguntasAut;
                  final hayVacia =
                      _autPreguntaCtrls.any((c) => c.text.trim().isEmpty);

                  return Container(
                    key: const ValueKey('nueva_tarea_aut_card'),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: autColor.withValues(alpha: isDark ? 0.10 : 0.06),
                      border: Border.all(
                        color: autColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: autColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.psychology_rounded,
                                color: autColor,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Preguntas de Autoevaluación (5 pts)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Edita las preguntas o añade otras. El estudiante se autocalifica del 1 al 5 y responde estas preguntas desde su app.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: autColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${_autPreguntaCtrls.length}/$_maxPreguntasAut',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: autColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (var i = 0; i < _autPreguntaCtrls.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 10),
                                  width: 24,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: autColor.withValues(alpha: 0.18),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: autColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    key: ValueKey('aut_pregunta_field_$i'),
                                    controller: _autPreguntaCtrls[i],
                                    maxLines: null,
                                    onChanged: (_) => setState(() {}),
                                    style: const TextStyle(fontSize: 13),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: 'Escribe la pregunta...',
                                      filled: true,
                                      fillColor: isDark
                                          ? Colors.white.withValues(alpha: 0.05)
                                          : Colors.white,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: autColor.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: autColor.withValues(
                                            alpha: 0.25,
                                          ),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: BorderSide(
                                          color: autColor,
                                          width: 1.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_autPreguntaCtrls.length > 1)
                                  IconButton(
                                    tooltip: 'Quitar pregunta',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: Colors.redAccent,
                                    ),
                                    onPressed: () => _eliminarPreguntaAut(i),
                                  ),
                              ],
                            ),
                          ),
                        if (puedeAgregar) ...[
                          const SizedBox(height: 2),
                          OutlinedButton.icon(
                            key: const ValueKey('btn_agregar_pregunta_aut'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: autColor,
                              side: BorderSide(color: autColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            onPressed: _agregarPreguntaAut,
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text(
                              'Agregar pregunta',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'Sugerencias rápidas',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _sugerenciasAut
                              .asMap()
                              .entries
                              .map((entry) {
                            final idx = entry.key;
                            final s = entry.value;
                            final usado = usadas.contains(s.toLowerCase());
                            return ActionChip(
                              key: ValueKey('aut_chip_$idx'),
                              avatar: Icon(
                                usado ? Icons.check_rounded : Icons.add_rounded,
                                size: 14,
                                color: usado ? autColor : Colors.grey,
                              ),
                              label: Text(
                                s,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      usado ? FontWeight.w700 : FontWeight.w600,
                                  color: usado ? autColor : null,
                                ),
                              ),
                              backgroundColor: usado
                                  ? autColor.withValues(alpha: 0.14)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : Colors.white),
                              side: BorderSide(
                                color: usado
                                    ? autColor
                                    : autColor.withValues(alpha: 0.28),
                              ),
                              onPressed:
                                  usado || (!puedeAgregar && !hayVacia)
                                      ? null
                                      : () => _usarSugerenciaAut(s),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No requiere entrega de archivo ni temario. Se califica sobre 5 puntos según Ley 070.',
                          style: TextStyle(
                            fontSize: 11,
                            color: autColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ] else ...[
              // Puntaje máximo
              TextFormField(
                key: const ValueKey('nueva_tarea_puntaje_field'),
                controller: _puntajeCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Puntaje máximo *',
                  hintText: 'Ej: 45',
                  suffixText: 'pts',
                  prefixIcon: const Icon(Icons.grade_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) => _puntajeEditado = true,
                validator: (v) {
                  final parsed = double.tryParse(v?.trim() ?? '');
                  if (parsed == null || parsed <= 0 || parsed > 100) {
                    return 'Ingresa un puntaje válido (1 a 100)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Instrucciones detalladas
              TextFormField(
                controller: _instruccionesCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Instrucciones y consigna para el estudiante',
                  hintText:
                      'Describe claramente los pasos, ejercicios a resolver, formato de entrega y criterios...',
                  alignLabelWithHint: true,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 54),
                    child: Icon(Icons.format_list_bulleted_rounded),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Descripción breve / notas adicionales
              TextFormField(
                controller: _descripcionCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText:
                      'Descripción corta u observación adicional (opcional)',
                  hintText: 'Ej: Traer resuelto en el cuaderno de prácticas',
                  prefixIcon: const Icon(Icons.notes_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Sección de Fechas
            Text('Plazo y Entrega', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: theme.colorScheme.primary)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _seleccionarFechaLimite,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Fecha límite de entrega', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.event_rounded, size: 18, color: theme.colorScheme.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _fechaLimite != null ? _fmtFechaLegible(_fechaLimite!) : 'Sin fecha',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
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
                    onTap: _seleccionarHoraLimite,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Hora límite', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.access_time_rounded, size: 18, color: theme.colorScheme.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _horaLimite != null ? _horaLimite!.format(context) : '23:59',
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),


            if (!_esAut) ...[
              // Tema del Temario (opcional)
              temarioAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
                data: (temas) {
                  if (temas.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: DropdownButtonFormField<int?>(
                      initialValue: _temaId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Vincular a un tema del temario (opcional)',
                        prefixIcon: const Icon(Icons.bookmark_outline_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Ninguno (Tarea independiente)'),
                        ),
                        ...temas.map(
                          (t) => DropdownMenuItem(
                            value: t.temaId,
                            child: Text(
                              t.temaTitulo,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _temaId = v),
                    ),
                  );
                },
              ),

              // Foto / Guía de trabajo adjunta
              Text(
                'Material de Apoyo Adjunto',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _elegirFoto,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.3),
                      style: BorderStyle.solid,
                    ),
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.03)
                        : Colors.grey.shade50,
                  ),
                  child: _fotoAdjunta == null
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Adjuntar foto o imagen de la guía',
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                _fotoAdjunta!,
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Imagen adjuntada',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    'Toca para cambiar de archivo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.red,
                              ),
                              onPressed: () =>
                                  setState(() => _fotoAdjunta = null),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 18),

              // Modalidad de Entrega por Plataforma
              Container(
                decoration: BoxDecoration(
                  color: _permiteEntregaArchivo
                      ? (isDark
                          ? const Color(0xFF0288D1).withValues(alpha: 0.12)
                          : const Color(0xFFE0F2FE))
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.03)
                          : Colors.grey.shade50),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _permiteEntregaArchivo
                        ? const Color(0xFF0288D1).withValues(alpha: 0.5)
                        : theme.dividerColor.withValues(alpha: 0.25),
                    width: _permiteEntregaArchivo ? 1.5 : 1,
                  ),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  borderRadius: BorderRadius.circular(16),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    secondary: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _permiteEntregaArchivo
                            ? const Color(0xFF0288D1)
                            : Colors.grey.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.cloud_upload_rounded,
                        color:
                            _permiteEntregaArchivo ? Colors.white : Colors.grey,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Práctica entregable por plataforma',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: Text(
                      _permiteEntregaArchivo
                          ? 'Los estudiantes podrán subir fotos, documentos o PDFs de su práctica desde la plataforma.'
                          : 'Entrega física / presencial en clase.',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    value: _permiteEntregaArchivo,
                    activeThumbColor: accent,
                    onChanged: (v) {
                      setState(() {
                        _permiteEntregaArchivo = v;
                        if (v && _fechaLimite == null) {
                          _fechaLimite =
                              DateTime.now().add(const Duration(days: 3));
                          _horaLimite = const TimeOfDay(hour: 23, minute: 59);
                        }
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Visibilidad para padres
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  title: const Text('Publicar para padres y estudiantes', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                  subtitle: const Text(
                    'Aparecerá en su calendario de tareas y recibirán notificación.',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  value: _visibleParaPadres,
                  activeThumbColor: accent,
                  onChanged: (v) => setState(() => _visibleParaPadres = v),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Botón Guardar / Asignar Tarea
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: isDark ? const Color(0xFF141414) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 2,
                ),
                onPressed: _guardando ? null : _guardar,
                icon: _guardando
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: isDark ? const Color(0xFF141414) : Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        _esEdicion ? Icons.save_rounded : Icons.send_rounded,
                      ),
                label: Text(
                  _esEdicion
                      ? (_guardando ? 'Guardando cambios...' : 'Guardar Cambios')
                      : (_esAut
                          ? (_guardando
                              ? 'Publicando...'
                              : 'Publicar Autoevaluación')
                          : (_guardando
                              ? 'Asignando tarea...'
                              : 'Asignar Tarea al Curso')),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 24),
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
}
