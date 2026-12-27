// screens/dashboard/docente/tareas/nueva_tarea_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';
import 'crear_evaluacion_ia_screen.dart';

class NuevaTareaScreen extends ConsumerStatefulWidget {
  const NuevaTareaScreen({
    super.key,
    required this.materia,
    this.dimensionInicial,
  });

  final MateriaDocenteNotas materia;
  final CodigoDimension? dimensionInicial;

  @override
  ConsumerState<NuevaTareaScreen> createState() => _NuevaTareaScreenState();
}

class _NuevaTareaScreenState extends ConsumerState<NuevaTareaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _instruccionesCtrl = TextEditingController();
  final _puntajeCtrl = TextEditingController();

  CodigoDimension _dimension = CodigoDimension.hac; // Por defecto HACER para tareas
  final DateTime _fechaAsignacion = DateTime.now();
  DateTime? _fechaLimite;
  TimeOfDay? _horaLimite;
  int? _temaId;
  bool _visibleParaPadres = true; // Por defecto visible para los alumnos y padres
  bool _permiteEntregaArchivo = true; // Práctica entregable por plataforma
  bool _guardando = false;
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

  @override
  void initState() {
    super.initState();
    if (widget.dimensionInicial != null) {
      _dimension = widget.dimensionInicial!;
    }
    final p = _puntajePorDefecto(_dimension);
    _puntajeCtrl.text = p.toInt().toString();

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
    super.dispose();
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

    setState(() => _guardando = true);

    try {
      final puntaje = double.tryParse(_puntajeCtrl.text.trim()) ?? 100;
      final fechaLimiteStr = _fechaLimite != null ? _fmtFecha(_fechaLimite!) : null;

      final ev = await NotasDocenteService.crearEvaluacion(
        asignacionDocenteId: widget.materia.asignacionId,
        dimensionEvaluacionId: dimensionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId!,
        nombre: _tituloCtrl.text.trim(),
        tipo: TipoEvaluacion.tarea, // Especializado como Tarea
        descripcion: _descripcionCtrl.text.trim().isEmpty ? null : _descripcionCtrl.text.trim(),
        instrucciones: _instruccionesCtrl.text.trim().isEmpty ? null : _instruccionesCtrl.text.trim(),
        fecha: _fmtFecha(_fechaAsignacion),
        fechaLimite: fechaLimiteStr,
        temaId: _temaId,
        puntajeMaximo: puntaje,
        pesoEnDimension: 1,
        visibleParaPadres: _visibleParaPadres,
        permiteEntregaArchivo: _permiteEntregaArchivo,
      );

      if (_fotoAdjunta != null) {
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
      ref.invalidate(misMateriasNotasProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(child: Text('¡Tarea "${ev.nombre}" asignada con éxito!')),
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
          SnackBar(content: Text('Error al asignar tarea: $e'), backgroundColor: Colors.red),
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
    // final dimensionesAsync = ref.watch(dimensionesProvider);

    // Sincronizar automáticamente el puntaje con la BD cuando termine de cargar
    ref.listen(dimensionesProvider, (prev, next) {
      next.whenData((dims) {
        if (_puntajeCtrl.text.isEmpty || _puntajeCtrl.text == '35') {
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
                titulo: 'Nueva Tarea',
                subtitulo:
                    '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                trailingIcon: Icons.add_task_rounded,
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
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final creada = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => CrearEvaluacionIaScreen(materia: widget.materia)),
                );
                if (creada == true && context.mounted) {
                  Navigator.pop(context, true);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: accent),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Genera preguntas interactivas y autocorregibles con Gemini.',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: accent, size: 20),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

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

            // Instrucciones detalladas
            TextFormField(
              controller: _instruccionesCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Instrucciones y consigna para el estudiante',
                hintText: 'Describe claramente los pasos, ejercicios a resolver, formato de entrega y criterios...',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 54),
                  child: Icon(Icons.format_list_bulleted_rounded),
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),

            // Descripción breve / notas adicionales
            TextFormField(
              controller: _descripcionCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Descripción corta u observación adicional (opcional)',
                hintText: 'Ej: Traer resuelto en el cuaderno de prácticas',
                prefixIcon: const Icon(Icons.notes_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),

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
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Ninguno (Tarea independiente)')),
                      ...temas.map(
                        (t) => DropdownMenuItem(
                          value: t.temaId,
                          child: Text(t.temaTitulo, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _temaId = v),
                  ),
                );
              },
            ),

            // Foto / Guía de trabajo adjunta
            Text('Material de Apoyo Adjunto', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: theme.colorScheme.primary)),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _elegirFoto,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3), style: BorderStyle.solid),
                  color: isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade50,
                ),
                child: _fotoAdjunta == null
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined, color: theme.colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Adjuntar foto o imagen de la guía',
                            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.w600),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(_fotoAdjunta!, width: 50, height: 50, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Imagen adjuntada', style: TextStyle(fontWeight: FontWeight.w700)),
                                Text('Toca para cambiar de archivo', style: TextStyle(fontSize: 11, color: Colors.grey)),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, color: Colors.red),
                            onPressed: () => setState(() => _fotoAdjunta = null),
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
                    ? (isDark ? const Color(0xFF0288D1).withValues(alpha: 0.12) : const Color(0xFFE0F2FE))
                    : (isDark ? Colors.white.withValues(alpha: 0.03) : Colors.grey.shade50),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _permiteEntregaArchivo
                      ? const Color(0xFF0288D1).withValues(alpha: 0.5)
                      : theme.dividerColor.withValues(alpha: 0.25),
                  width: _permiteEntregaArchivo ? 1.5 : 1,
                ),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                secondary: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _permiteEntregaArchivo ? const Color(0xFF0288D1) : Colors.grey.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.cloud_upload_rounded,
                    color: _permiteEntregaArchivo ? Colors.white : Colors.grey,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'Práctica entregable por plataforma',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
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
                      _fechaLimite = DateTime.now().add(const Duration(days: 3));
                      _horaLimite = const TimeOfDay(hour: 23, minute: 59);
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: 14),

            // Visibilidad para padres
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.dividerColor.withValues(alpha: 0.25)),
              ),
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
                    : const Icon(Icons.send_rounded),
                label: Text(
                  _guardando ? 'Asignando tarea...' : 'Asignar Tarea al Curso',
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
