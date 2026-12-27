// screens/dashboard/docente/notas/nueva_evaluacion_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';

class NuevaEvaluacionScreen extends ConsumerStatefulWidget {
  const NuevaEvaluacionScreen({super.key, required this.materia});
  final MateriaDocenteNotas materia;

  @override
  ConsumerState<NuevaEvaluacionScreen> createState() =>
      _NuevaEvaluacionScreenState();
}

class _NuevaEvaluacionScreenState extends ConsumerState<NuevaEvaluacionScreen> {
  final _nombreCtrl = TextEditingController();
  final _descripcionCtrl = TextEditingController();
  final _instruccionesCtrl = TextEditingController();
  final _puntajeCtrl = TextEditingController(text: '100');
  final _pesoCtrl = TextEditingController(text: '1');

  CodigoDimension _dimension = CodigoDimension.sab;
  TipoEvaluacion? _tipo;
  DateTime? _fecha;
  DateTime? _fechaLimite;
  int? _temaId;
  bool _visibleParaPadres = false;
  bool _guardando = false;

  final List<CriterioRubrica> _criterios = [];
  File? _foto;

  double _puntajePorDefecto(CodigoDimension dim) {
    final dims = ref.read(dimensionesProvider).valueOrNull;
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

  bool get _esAut => _dimension == CodigoDimension.aut;
  bool get _esSer => _dimension == CodigoDimension.ser;
  double get _puntajeMaximo =>
      double.tryParse(_puntajeCtrl.text) ?? _puntajePorDefecto(_dimension);

  @override
  void initState() {
    super.initState();
    _puntajeCtrl.text = _puntajePorDefecto(_dimension).toInt().toString();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _descripcionCtrl.dispose();
    _instruccionesCtrl.dispose();
    _puntajeCtrl.dispose();
    _pesoCtrl.dispose();
    super.dispose();
  }

  void _cambiarDimension(CodigoDimension dim) {
    setState(() {
      _dimension = dim;
      _tipo = dimensionesConfig[dim]!.tiposPermitidos.isNotEmpty
          ? dimensionesConfig[dim]!.tiposPermitidos.first
          : null;
      _puntajeCtrl.text = _puntajePorDefecto(dim).toInt().toString();
      if (dim == CodigoDimension.aut) {
        _visibleParaPadres = true;
      }
      _temaId = null;
    });
  }

  Future<void> _elegirFoto() async {
    final picker = ImagePicker();
    final imagen = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (imagen != null) setState(() => _foto = File(imagen.path));
  }

  String _fmtFecha(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _guardar() async {
    if (widget.materia.periodoEvaluacionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay un trimestre activo para registrar la evaluación.',
          ),
        ),
      );
      return;
    }
    if (_nombreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresá un nombre para la evaluación')),
      );
      return;
    }
    final dimensiones = ref.read(dimensionesProvider).valueOrNull;
    if (dimensiones == null || dimensiones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudieron cargar las dimensiones. Reintentá.'),
        ),
      );
      return;
    }
    final dimensionMatch = dimensiones.where((d) => d.codigo == _dimension);
    final dimensionId = dimensionMatch.isNotEmpty
        ? dimensionMatch.first.id
        : dimensiones.first.id;

    final sumaRubrica = _criterios.fold<double>(
      0,
      (s, c) => s + c.puntosPosibles,
    );
    if (_criterios.isNotEmpty && sumaRubrica > _puntajeMaximo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La suma de la rúbrica no puede superar el puntaje máximo',
          ),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    final pasos = <String>[];
    final errores = <String>[];
    try {
      final ev = await NotasDocenteService.crearEvaluacion(
        asignacionDocenteId: widget.materia.asignacionId,
        dimensionEvaluacionId: dimensionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId!,
        nombre: _nombreCtrl.text.trim(),
        tipo: _esAut ? null : _tipo,
        descripcion: _descripcionCtrl.text.trim().isEmpty
            ? null
            : _descripcionCtrl.text.trim(),
        instrucciones: _instruccionesCtrl.text.trim().isEmpty
            ? null
            : _instruccionesCtrl.text.trim(),
        fecha: _fecha == null ? null : _fmtFecha(_fecha!),
        fechaLimite: _fechaLimite == null ? null : _fmtFecha(_fechaLimite!),
        temaId: _temaId,
        puntajeMaximo: _esAut ? 5 : _puntajeMaximo,
        pesoEnDimension: _esAut ? 1 : (double.tryParse(_pesoCtrl.text) ?? 1),
        visibleParaPadres: _esAut ? true : _visibleParaPadres,
      );
      pasos.add('Evaluación creada');

      if (_foto != null) {
        try {
          await NotasDocenteService.subirFoto(ev.id, _foto!);
          pasos.add('Foto subida');
        } catch (e) {
          errores.add('Foto: $e');
        }
      }

      final criteriosValidos = _criterios
          .where((c) => c.criterio.trim().isNotEmpty && c.puntosPosibles > 0)
          .toList();
      if (criteriosValidos.isNotEmpty) {
        try {
          await NotasDocenteService.reemplazarRubrica(ev.id, criteriosValidos);
          pasos.add('Rúbrica guardada (${criteriosValidos.length} criterios)');
        } catch (e) {
          errores.add('Rúbrica: $e');
        }
      }

      if (mounted) {
        ref.invalidate(
          evaluacionesProvider((
            asignacionId: widget.materia.asignacionId,
            periodoEvaluacionId: widget.materia.periodoEvaluacionId,
          )),
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errores.isEmpty
                  ? pasos.join(' · ')
                  : '${pasos.join(' · ')} — ⚠️ ${errores.join(' · ')}',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo crear la evaluación: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dimensionesAsync = ref.watch(dimensionesProvider);
    final tiposPermitidos = dimensionesConfig[_dimension]!.tiposPermitidos;

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Nueva evaluación',
                subtitulo:
                    '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                trailingIcon: Icons.add_chart_rounded,
              ),
              Expanded(
                child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dimensión',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: CodigoDimension.values.map((dim) {
                final cfg = dimensionesConfig[dim]!;
                final color = Color(cfg.colorHex);
                final selected = _dimension == dim;
                return ChoiceChip(
                  label: Text('${cfg.label} (${cfg.porcentaje}%)'),
                  selected: selected,
                  onSelected: (_) => _cambiarDimension(dim),
                  selectedColor: color.withValues(alpha: 0.18),
                  labelStyle: TextStyle(
                    color: selected ? color : null,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                  side: BorderSide(
                    color: selected
                        ? color
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre de la evaluación',
                hintText: 'Ej. Examen Unidad 3',
              ),
            ),
            const SizedBox(height: 12),

            // AUT: solo muestra las preguntas fijas, nada de puntaje/rúbrica/tema
            if (_esAut) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Color(
                      dimensionesConfig[_dimension]!.colorHex,
                    ).withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Preguntas de autoreflexión',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...preguntasAutoevaluacion.asMap().entries.map(
                      (e) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '${e.key + 1}. ${e.value}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'El estudiante responde estas preguntas desde la app. Vos aprobás su reflexión.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SelectorFecha(
                      label: 'Fecha',
                      fecha: _fecha,
                      onPick: (d) => setState(() => _fecha = d),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SelectorFecha(
                      label: 'Fecha límite de autoevaluación',
                      fecha: _fechaLimite,
                      onPick: (d) => setState(() => _fechaLimite = d),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            if (!_esAut) ...[
              if (tiposPermitidos.isNotEmpty) ...[
                const Text(
                  'Tipo',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tiposPermitidos.map((t) {
                    final selected = _tipo == t;
                    return ChoiceChip(
                      label: Text(
                        t.label,
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      selected: selected,
                      onSelected: (_) => setState(() => _tipo = t),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _puntajeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Puntaje máximo',
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _pesoCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Peso en dimensión',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SelectorFecha(
                      label: 'Fecha',
                      fecha: _fecha,
                      onPick: (d) => setState(() => _fecha = d),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SelectorFecha(
                      label: 'Fecha límite',
                      fecha: _fechaLimite,
                      onPick: (d) => setState(() => _fechaLimite = d),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Selector de tema — solo tiene sentido pedagógico en SAB/HAC
              if (!_esSer)
                _SelectorTema(
                  gradoMateriaId: widget.materia.gradoMateriaId,
                  periodoEvaluacionId: widget.materia.periodoEvaluacionId,
                  temaId: _temaId,
                  onChanged: (id) => setState(() => _temaId = id),
                ),
            ],

            const SizedBox(height: 12),
            TextField(
              controller: _descripcionCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _instruccionesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Instrucciones para el estudiante (opcional)',
              ),
            ),
            const SizedBox(height: 16),

            if (!_esAut) ...[
              // ── Foto del enunciado ──
              const Text(
                'Foto del enunciado (opcional)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              if (_foto == null)
                OutlinedButton.icon(
                  onPressed: _elegirFoto,
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Elegir imagen'),
                )
              else
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        _foto!,
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: InkWell(
                        onTap: () => setState(() => _foto = null),
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),

              // ── Rúbrica ──
              _EditorRubrica(
                criterios: _criterios,
                puntajeMaximo: _puntajeMaximo,
                onChanged: (nuevos) => setState(() {
                  _criterios
                    ..clear()
                    ..addAll(nuevos);
                }),
              ),
              const SizedBox(height: 12),
            ],

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Visible para padres y estudiantes',
                style: TextStyle(fontSize: 13),
              ),
              value: _visibleParaPadres,
              onChanged: (v) => setState(() => _visibleParaPadres = v),
            ),
            const SizedBox(height: 8),
            if (dimensionesAsync.hasError)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'No se pudieron cargar las dimensiones. Revisá tu conexión.',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (_guardando || !dimensionesAsync.hasValue)
                    ? null
                    : _guardar,
                icon: _guardando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add),
                label: Text(_guardando ? 'Creando...' : 'Crear evaluación'),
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

class _SelectorFecha extends StatelessWidget {
  const _SelectorFecha({
    required this.label,
    required this.fecha,
    required this.onPick,
  });
  final String label;
  final DateTime? fecha;
  final void Function(DateTime) onPick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final elegida = await showDatePicker(
          context: context,
          initialDate: fecha ?? DateTime.now(),
          firstDate: DateTime(DateTime.now().year - 1),
          lastDate: DateTime(DateTime.now().year + 1),
        );
        if (elegida != null) onPick(elegida);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label),
        child: Text(
          fecha == null
              ? '—'
              : '${fecha!.day.toString().padLeft(2, '0')}/${fecha!.month.toString().padLeft(2, '0')}/${fecha!.year}',
        ),
      ),
    );
  }
}

class _SelectorTema extends ConsumerWidget {
  const _SelectorTema({
    required this.gradoMateriaId,
    required this.periodoEvaluacionId,
    required this.temaId,
    required this.onChanged,
  });
  final int gradoMateriaId;
  final int? periodoEvaluacionId;
  final int? temaId;
  final void Function(int?) onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temarioAsync = ref.watch(temarioProvider(gradoMateriaId));
    return temarioAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (temas) {
        if (temas.isEmpty) return const SizedBox.shrink();
        final unidades = UnidadConTemas.agrupar(temas);
        return DropdownButtonFormField<int?>(
          initialValue: temaId,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Vincular a tema (opcional)',
          ),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Sin tema específico'),
            ),
            for (final u in unidades) ...[
              DropdownMenuItem<int?>(
                enabled: false,
                value: -u.unidadId,
                child: Text(
                  'Unidad ${u.numero}: ${u.titulo}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 11.5,
                  ),
                ),
              ),
              for (final t in u.temas)
                DropdownMenuItem<int?>(
                  value: t.temaId,
                  child: Text(
                    '   ${t.temaTitulo}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ],
          onChanged: (v) {
            if (v != null && v < 0) {
              return; // tap en encabezado de unidad (deshabilitado, no debería disparar)
            }
            onChanged(v);
          },
        );
      },
    );
  }
}

class _EditorRubrica extends StatelessWidget {
  const _EditorRubrica({
    required this.criterios,
    required this.puntajeMaximo,
    required this.onChanged,
  });
  final List<CriterioRubrica> criterios;
  final double puntajeMaximo;
  final void Function(List<CriterioRubrica>) onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suma = criterios.fold<double>(0, (s, c) => s + c.puntosPosibles);
    final excede = suma > puntajeMaximo;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Rúbrica (opcional)',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => onChanged([
                    ...criterios,
                    CriterioRubrica(criterio: '', puntosPosibles: 0),
                  ]),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Agregar criterio'),
                ),
              ],
            ),
          ),
          if (criterios.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Suma de criterios',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                      Text(
                        '${suma.toStringAsFixed(0)} / ${puntajeMaximo.toStringAsFixed(0)} pts',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: excede ? Colors.red : const Color(0xFF16A34A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: puntajeMaximo > 0
                          ? (suma / puntajeMaximo).clamp(0, 1)
                          : 0,
                      minHeight: 5,
                      backgroundColor: theme.dividerColor.withValues(
                        alpha: 0.15,
                      ),
                      valueColor: AlwaysStoppedAnimation(
                        excede ? Colors.red : const Color(0xFF16A34A),
                      ),
                    ),
                  ),
                  if (excede)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'La suma excede el puntaje máximo',
                          style: TextStyle(fontSize: 10.5, color: Colors.red),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...criterios.asMap().entries.map((entry) {
              final i = entry.key;
              final c = entry.value;
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        initialValue: c.criterio,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Criterio',
                        ),
                        onChanged: (v) {
                          final nuevos = [...criterios];
                          nuevos[i] = CriterioRubrica(
                            criterio: v,
                            puntosPosibles: c.puntosPosibles,
                          );
                          onChanged(nuevos);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        initialValue: c.puntosPosibles == 0
                            ? ''
                            : c.puntosPosibles.toString(),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Pts',
                        ),
                        onChanged: (v) {
                          final nuevos = [...criterios];
                          nuevos[i] = CriterioRubrica(
                            criterio: c.criterio,
                            puntosPosibles: double.tryParse(v) ?? 0,
                          );
                          onChanged(nuevos);
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Colors.grey,
                      ),
                      onPressed: () {
                        final nuevos = [...criterios]..removeAt(i);
                        onChanged(nuevos);
                      },
                    ),
                  ],
                ),
              );
            }),
          ] else
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Text(
                'Sin criterios todavía. La evaluación se puede crear sin rúbrica.',
                style: TextStyle(fontSize: 11.5, color: Colors.grey),
              ),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
