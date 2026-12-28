// screens/dashboard/docente/tareas/configurar_ser_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';
import 'planilla_ser_screen.dart';

/// Pantalla para crear rápidamente los aspectos de la dimensión **SER (10%)**
/// (ej. Puntualidad, Respeto, Responsabilidad) sobre 10 puntos y pasar
/// directamente a calificarlos todos juntos en [PlanillaSerScreen].
class ConfigurarSerScreen extends ConsumerStatefulWidget {
  const ConfigurarSerScreen({
    super.key,
    required this.materia,
    this.aspectosExistentes = const [],
  });

  final MateriaDocenteNotas materia;
  final List<Evaluacion> aspectosExistentes;

  @override
  ConsumerState<ConfigurarSerScreen> createState() =>
      _ConfigurarSerScreenState();
}

class _ConfigurarSerScreenState extends ConsumerState<ConfigurarSerScreen> {
  static const int _maxAspectos = 5;
  static const Color _serColor = Color(0xFF10B981);
  static const List<String> _sugerencias = [
    'Puntualidad',
    'Respeto',
    'Responsabilidad',
    'Participación',
    'Disciplina',
    'Trabajo en equipo',
    'Orden / Uniforme',
    'Solidaridad',
  ];

  final List<TextEditingController> _aspectoCtrls = [];
  bool _visibleParaPadres = true;
  bool _guardando = false;

  int get _cupoRestante =>
      (_maxAspectos - widget.aspectosExistentes.length).clamp(0, _maxAspectos);

  bool get _puedeAgregarMas =>
      widget.aspectosExistentes.length + _aspectoCtrls.length < _maxAspectos;

  @override
  void initState() {
    super.initState();
    if (widget.aspectosExistentes.isEmpty) {
      for (final nombre in const ['Puntualidad', 'Respeto', 'Responsabilidad']) {
        _aspectoCtrls.add(TextEditingController(text: nombre));
      }
    } else if (_cupoRestante > 0) {
      _aspectoCtrls.add(TextEditingController());
    }
  }

  @override
  void dispose() {
    for (final ctrl in _aspectoCtrls) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _agregarAspecto([String texto = '']) {
    if (!_puedeAgregarMas) return;
    setState(() => _aspectoCtrls.add(TextEditingController(text: texto)));
  }

  void _eliminarAspecto(int index) {
    if (_aspectoCtrls.length <= 1) return;
    setState(() {
      final ctrl = _aspectoCtrls.removeAt(index);
      ctrl.dispose();
    });
  }

  void _usarSugerencia(String sugerencia) {
    final target = sugerencia.toLowerCase();
    final yaExiste = widget.aspectosExistentes
            .any((e) => e.nombre.trim().toLowerCase() == target) ||
        _aspectoCtrls.any((c) => c.text.trim().toLowerCase() == target);
    if (yaExiste) return;

    final vacioIdx = _aspectoCtrls.indexWhere((c) => c.text.trim().isEmpty);
    if (vacioIdx >= 0) {
      setState(() => _aspectoCtrls[vacioIdx].text = sugerencia);
    } else {
      _agregarAspecto(sugerencia);
    }
  }

  String _fmtFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _guardarYCalificar() async {
    final periodoId = widget.materia.periodoEvaluacionId;
    if (periodoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay un trimestre activo para esta materia.'),
        ),
      );
      return;
    }

    final existentesLower = widget.aspectosExistentes
        .map((e) => e.nombre.trim().toLowerCase())
        .toSet();
    final nuevosNombres = <String>[];
    final vistos = <String>{...existentesLower};

    for (final ctrl in _aspectoCtrls) {
      final nombre = ctrl.text.trim();
      if (nombre.isEmpty) continue;
      final key = nombre.toLowerCase();
      if (vistos.add(key)) {
        nuevosNombres.add(nombre);
      }
    }

    if (nuevosNombres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa al menos un aspecto nuevo para el SER.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final dimensiones = await ref.read(dimensionesProvider.future);
      final serDim = dimensiones.firstWhere(
        (d) => d.codigo == CodigoDimension.ser,
        orElse: () => dimensiones.first,
      );
      final hoy = _fmtFecha(DateTime.now());
      final creadas = <Evaluacion>[];

      for (final nombre in nuevosNombres) {
        final ev = await NotasDocenteService.crearEvaluacion(
          asignacionDocenteId: widget.materia.asignacionId,
          dimensionEvaluacionId: serDim.id,
          periodoEvaluacionId: periodoId,
          nombre: nombre,
          tipo: TipoEvaluacion.participacion,
          descripcion: 'Aspecto de la dimensión SER (sobre 10 pts)',
          fecha: hoy,
          puntajeMaximo: 10,
          pesoEnDimension: 1,
          visibleParaPadres: _visibleParaPadres,
          permiteEntregaArchivo: false,
        );
        creadas.add(ev);
      }

      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: periodoId,
        )),
      );
      ref.invalidate(misMateriasNotasProvider);

      if (!mounted) return;
      final todasSer = [...widget.aspectosExistentes, ...creadas];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            creadas.length == 1
                ? 'Aspecto "${creadas.first.nombre}" creado'
                : '${creadas.length} aspectos del SER creados',
          ),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlanillaSerScreen(
            materia: widget.materia,
            evaluacionesSer: todasSer,
          ),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al crear aspectos del SER: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final isDark = p.isDark;
    final trimestreLabel =
        widget.materia.trimestreNombre ?? widget.materia.periodoNombre;

    final nombresActivos = <String>{
      ...widget.aspectosExistentes.map((e) => e.nombre.trim().toLowerCase()),
      ..._aspectoCtrls.map((c) => c.text.trim().toLowerCase()),
    };

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Aspectos del SER',
                subtitulo:
                    '${widget.materia.materiaNombre} · $trimestreLabel',
                trailingIcon: Icons.verified_user_rounded,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    // Banner informativo
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _serColor.withValues(alpha: isDark ? 0.12 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _serColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          const DocenteIconBox(
                            icon: Icons.verified_user_rounded,
                            color: _serColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Evaluación del SER (10%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Cada aspecto vale 10 pts y se promedia automáticamente para la nota del SER. No requiere entregas de archivo.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.subtitleColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (widget.aspectosExistentes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const DocenteSectionHeader(
                        icon: Icons.check_circle_outline_rounded,
                        titulo: 'Ya configurados',
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: widget.aspectosExistentes
                            .map(
                              (e) => DocenteBadgePill(
                                label: '${e.nombre} (${e.puntajeMaximo.toInt()} pts)',
                                color: _serColor,
                              ),
                            )
                            .toList(),
                      ),
                    ],

                    const SizedBox(height: 18),
                    DocenteSectionHeader(
                      icon: Icons.tune_rounded,
                      titulo: widget.aspectosExistentes.isEmpty
                          ? 'Aspectos a evaluar'
                          : 'Agregar nuevos aspectos',
                      countLabel:
                          '${widget.aspectosExistentes.length + _aspectoCtrls.length}/$_maxAspectos',
                    ),
                    const SizedBox(height: 10),

                    if (_cupoRestante == 0)
                      DocenteSurfaceCard(
                        accentOverride: _serColor,
                        child: Text(
                          'Ya alcanzaste el máximo de $_maxAspectos aspectos para el SER en este trimestre.',
                          style: TextStyle(
                            fontSize: 13,
                            color: p.subtitleColor,
                          ),
                        ),
                      )
                    else ...[
                      for (var i = 0; i < _aspectoCtrls.length; i++)
                        DocenteSurfaceCard(
                          accentOverride: _serColor,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _serColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${widget.aspectosExistentes.length + i + 1}',
                                  style: const TextStyle(
                                    color: _serColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  key: ValueKey('ser_aspecto_field_$i'),
                                  controller: _aspectoCtrls[i],
                                  onChanged: (_) => setState(() {}),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: p.titleColor,
                                  ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: 'Ej: Puntualidad',
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              const DocenteBadgePill(
                                label: '10 pts',
                                color: _serColor,
                              ),
                              if (_aspectoCtrls.length > 1) ...[
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: 'Quitar aspecto',
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Colors.redAccent,
                                  ),
                                  onPressed: () => _eliminarAspecto(i),
                                ),
                              ],
                            ],
                          ),
                        ),

                      if (_puedeAgregarMas)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _serColor,
                              side: const BorderSide(color: _serColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            onPressed: _agregarAspecto,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text(
                              'Agregar aspecto',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),

                      const SizedBox(height: 18),
                      Text(
                        'Sugerencias rápidas',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: p.subtitleColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _sugerencias.map((s) {
                          final usado =
                              nombresActivos.contains(s.toLowerCase());
                          return ActionChip(
                            key: ValueKey('ser_chip_$s'),
                            avatar: Icon(
                              usado
                                  ? Icons.check_rounded
                                  : Icons.add_rounded,
                              size: 15,
                              color: usado ? _serColor : p.subtitleColor,
                            ),
                            label: Text(
                              s,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight:
                                    usado ? FontWeight.w800 : FontWeight.w600,
                                color: usado ? _serColor : p.titleColor,
                              ),
                            ),
                            backgroundColor: usado
                                ? _serColor.withValues(alpha: 0.14)
                                : p.cardBg,
                            side: BorderSide(
                              color: usado
                                  ? _serColor
                                  : p.subtitleColor.withValues(alpha: 0.25),
                            ),
                            onPressed:
                                usado || !_puedeAgregarMas &&
                                        !_aspectoCtrls.any(
                                          (c) => c.text.trim().isEmpty,
                                        )
                                    ? null
                                    : () => _usarSugerencia(s),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 18),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context)
                                .dividerColor
                                .withValues(alpha: 0.25),
                          ),
                        ),
                        child: Material(
                          type: MaterialType.transparency,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: SwitchListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            title: const Text(
                              'Publicar para padres y estudiantes',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            subtitle: const Text(
                              'Verán el detalle de cada aspecto en su libreta.',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                            value: _visibleParaPadres,
                            activeThumbColor: _serColor,
                            onChanged: (v) =>
                                setState(() => _visibleParaPadres = v),
                          ),
                        ),
                      ),

                      const SizedBox(height: 26),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          key: const ValueKey('btn_guardar_aspectos_ser'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _serColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _guardando ? null : _guardarYCalificar,
                          icon: _guardando
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.table_chart_rounded),
                          label: Text(
                            _guardando
                                ? 'Creando aspectos...'
                                : 'Crear y Calificar Curso',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
