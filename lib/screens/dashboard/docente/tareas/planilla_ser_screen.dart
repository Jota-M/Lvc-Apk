// screens/dashboard/docente/tareas/planilla_ser_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../widgets/docente_module_ui.dart';

/// Planilla unificada para calificar a todos los estudiantes en los distintos
/// aspectos del **SER (10%)** desde una sola pantalla, con cálculo de promedio
/// en vivo y botón rápido de nota base.
class PlanillaSerScreen extends ConsumerStatefulWidget {
  const PlanillaSerScreen({
    super.key,
    required this.materia,
    required this.evaluacionesSer,
  });

  final MateriaDocenteNotas materia;
  final List<Evaluacion> evaluacionesSer;

  @override
  ConsumerState<PlanillaSerScreen> createState() => _PlanillaSerScreenState();
}

class _PlanillaSerScreenState extends ConsumerState<PlanillaSerScreen> {
  static const Color _serColor = Color(0xFF10B981);

  final _busquedaCtrl = TextEditingController();
  final Map<int, Map<int, TextEditingController>> _ctrls = {};
  bool _inicializado = false;
  bool _guardando = false;
  bool _hayCambios = false;

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    for (final porEv in _ctrls.values) {
      for (final ctrl in porEv.values) {
        ctrl.dispose();
      }
    }
    super.dispose();
  }

  String _fmtNota(double? val) {
    if (val == null) return '';
    if (val == val.roundToDouble()) return val.round().toString();
    return val.toStringAsFixed(1);
  }

  double? _parseNota(String raw) {
    final limpio = raw.trim().replaceAll(',', '.');
    if (limpio.isEmpty) return null;
    return double.tryParse(limpio);
  }

  TextEditingController _ctrlPara(int matriculaId, int evaluacionId) {
    return _ctrls
        .putIfAbsent(matriculaId, () => {})
        .putIfAbsent(evaluacionId, () => TextEditingController());
  }

  void _inicializarControladores(
    List<CalificacionEstudiante> estudiantes,
    Map<int, Map<int, CalificacionEstudiante>> califsPorEv,
  ) {
    if (_inicializado) return;
    _inicializado = true;
    for (final est in estudiantes) {
      for (final ev in widget.evaluacionesSer) {
        final c = califsPorEv[ev.id]?[est.matriculaId];
        _ctrlPara(est.matriculaId, ev.id).text = _fmtNota(c?.puntajeObtenido);
      }
    }
  }

  double? _promedioEstudiante(int matriculaId) {
    double suma = 0;
    int cuenta = 0;
    for (final ev in widget.evaluacionesSer) {
      final raw = _ctrls[matriculaId]?[ev.id]?.text ?? '';
      final val = _parseNota(raw);
      final max = ev.puntajeMaximo > 0 ? ev.puntajeMaximo : 10.0;
      if (val != null && val >= 0 && val <= max) {
        suma += (val / max) * 10.0;
        cuenta++;
      }
    }
    if (cuenta == 0) return null;
    return suma / cuenta;
  }

  void _aplicarNotaBase(
    double base,
    List<CalificacionEstudiante> estudiantes,
  ) {
    setState(() {
      for (final est in estudiantes) {
        for (final ev in widget.evaluacionesSer) {
          final max = ev.puntajeMaximo > 0 ? ev.puntajeMaximo : 10.0;
          final ajustada = base.clamp(0.0, max);
          _ctrlPara(est.matriculaId, ev.id).text = _fmtNota(ajustada);
        }
      }
      _hayCambios = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Nota base ${_fmtNota(base)} aplicada (pulsa Guardar para confirmar).',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _guardarTodo(List<CalificacionEstudiante> estudiantes) async {
    // Validar antes de enviar
    for (final est in estudiantes) {
      for (final ev in widget.evaluacionesSer) {
        final raw = _ctrls[est.matriculaId]?[ev.id]?.text ?? '';
        if (raw.trim().isEmpty) continue;
        final val = _parseNota(raw);
        final max = ev.puntajeMaximo > 0 ? ev.puntajeMaximo : 10.0;
        if (val == null || val < 0 || val > max) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Nota inválida para ${est.nombreCompleto} en "${ev.nombre}" (0 a ${_fmtNota(max)}).',
              ),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
    }

    setState(() => _guardando = true);
    try {
      int totalGuardadas = 0;
      for (final ev in widget.evaluacionesSer) {
        final registros = <RegistroCalificacionItem>[];
        for (final est in estudiantes) {
          final raw = _ctrls[est.matriculaId]?[ev.id]?.text ?? '';
          final val = _parseNota(raw);
          if (val != null) {
            registros.add(
              RegistroCalificacionItem(
                matriculaId: est.matriculaId,
                puntajeObtenido: val,
                estaAusente: false,
              ),
            );
          }
        }
        if (registros.isNotEmpty) {
          await NotasDocenteService.registrarMasivo(
            evaluacionId: ev.id,
            registros: registros,
          );
          totalGuardadas += registros.length;
        }
      }

      for (final ev in widget.evaluacionesSer) {
        ref.invalidate(calificacionesEvaluacionProvider(ev.id));
      }
      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      ref.invalidate(misMateriasNotasProvider);

      if (!mounted) return;
      setState(() => _hayCambios = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            totalGuardadas == 0
                ? 'No había notas nuevas para guardar.'
                : '¡Calificaciones del SER guardadas ($totalGuardadas registros)!',
          ),
          backgroundColor: totalGuardadas == 0
              ? Colors.orange
              : const Color(0xFF16A34A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar calificaciones del SER: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _reintentar() {
    _inicializado = false;
    for (final ev in widget.evaluacionesSer) {
      ref.invalidate(calificacionesEvaluacionProvider(ev.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final trimestreLabel =
        widget.materia.trimestreNombre ?? widget.materia.periodoNombre;

    final asyncList = widget.evaluacionesSer
        .map((ev) => ref.watch(calificacionesEvaluacionProvider(ev.id)))
        .toList();
    final cargando = asyncList.any((a) => a.isLoading);
    final error = asyncList.where((a) => a.hasError).firstOrNull?.error;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Planilla SER',
                subtitulo:
                    '${widget.materia.materiaNombre} · $trimestreLabel',
                trailingIcon: Icons.verified_user_rounded,
              ),
              Expanded(
                child: cargando
                    ? Center(
                        child: CircularProgressIndicator(color: _serColor),
                      )
                    : error != null
                        ? DocentePullToRefreshState(
                            icon: Icons.cloud_off_rounded,
                            mensaje:
                                'Error al cargar estudiantes del SER.\n$error',
                            onRetry: _reintentar,
                          )
                        : _buildContenido(p, asyncList),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContenido(
    SelectorHijosPalette p,
    List<AsyncValue<List<CalificacionEstudiante>>> asyncList,
  ) {
    final califsPorEv = <int, Map<int, CalificacionEstudiante>>{};
    final estudiantesMap = <int, CalificacionEstudiante>{};

    for (var i = 0; i < widget.evaluacionesSer.length; i++) {
      final ev = widget.evaluacionesSer[i];
      final lista = asyncList[i].valueOrNull ?? const [];
      final mapa = <int, CalificacionEstudiante>{};
      for (final c in lista) {
        mapa[c.matriculaId] = c;
        estudiantesMap.putIfAbsent(c.matriculaId, () => c);
      }
      califsPorEv[ev.id] = mapa;
    }

    final estudiantes = estudiantesMap.values.toList()
      ..sort(
        (a, b) => a.nombreCompleto
            .toLowerCase()
            .compareTo(b.nombreCompleto.toLowerCase()),
      );

    if (estudiantes.isEmpty) {
      return DocentePullToRefreshState(
        icon: Icons.groups_outlined,
        mensaje: 'No hay estudiantes inscritos en este curso.',
        onRetry: _reintentar,
      );
    }

    _inicializarControladores(estudiantes, califsPorEv);

    final query = _busquedaCtrl.text.trim().toLowerCase();
    final filtrados = query.isEmpty
        ? estudiantes
        : estudiantes
            .where(
              (e) =>
                  e.nombreCompleto.toLowerCase().contains(query) ||
                  e.estudianteCodigo.toLowerCase().contains(query),
            )
            .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: DocenteSearchField(
            controller: _busquedaCtrl,
            hintText: 'Buscar estudiante...',
            onChanged: (_) => setState(() {}),
            onClear: () => setState(() {}),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    'Nota base:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.subtitleColor,
                    ),
                  ),
                ),
              ),
              for (final base in const [10.0, 9.0, 8.0, 7.0]) ...[
                PadreFilterPill(
                  key: ValueKey('ser_base_${base.toInt()}'),
                  label: '${base.toInt()} pts',
                  selected: false,
                  activeColor: _serColor,
                  onTap: () => _aplicarNotaBase(base, estudiantes),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: filtrados.length,
            itemBuilder: (context, idx) {
              final est = filtrados[idx];
              final prom = _promedioEstudiante(est.matriculaId);
              final promTexto = prom == null
                  ? 'Sin nota'
                  : 'Prom: ${_fmtNota(prom)} / 10';

              return DocenteSurfaceCard(
                accentOverride: _serColor,
                padding: const EdgeInsets.all(13),
                margin: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${idx + 1}. ${est.nombreCompleto}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: p.titleColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          key: ValueKey('ser_prom_${est.matriculaId}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: prom == null
                                ? Colors.grey.withValues(alpha: 0.14)
                                : _serColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            promTexto,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: prom == null ? Colors.grey : _serColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (widget.evaluacionesSer.length <= 3)
                      Row(
                        children: [
                          for (var j = 0;
                              j < widget.evaluacionesSer.length;
                              j++) ...[
                            if (j > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _AspectoNotaInput(
                                key: ValueKey(
                                  'ser_input_${est.matriculaId}_${widget.evaluacionesSer[j].id}',
                                ),
                                evaluacion: widget.evaluacionesSer[j],
                                controller: _ctrlPara(
                                  est.matriculaId,
                                  widget.evaluacionesSer[j].id,
                                ),
                                onChanged: () =>
                                    setState(() => _hayCambios = true),
                              ),
                            ),
                          ],
                        ],
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final ev in widget.evaluacionesSer)
                            SizedBox(
                              width: 110,
                              child: _AspectoNotaInput(
                                key: ValueKey(
                                  'ser_input_${est.matriculaId}_${ev.id}',
                                ),
                                evaluacion: ev,
                                controller: _ctrlPara(est.matriculaId, ev.id),
                                onChanged: () =>
                                    setState(() => _hayCambios = true),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: p.cardBg,
            border: Border(
              top: BorderSide(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : _serColor.withValues(alpha: 0.14),
              ),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              key: const ValueKey('btn_guardar_planilla_ser'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _serColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _guardando ? null : () => _guardarTodo(estudiantes),
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(
                _guardando
                    ? 'Guardando...'
                    : (_hayCambios
                        ? 'Guardar calificaciones SER *'
                        : 'Guardar calificaciones SER'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AspectoNotaInput extends StatelessWidget {
  const _AspectoNotaInput({
    super.key,
    required this.evaluacion,
    required this.controller,
    required this.onChanged,
  });

  final Evaluacion evaluacion;
  final TextEditingController controller;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final max = evaluacion.puntajeMaximo.toInt();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${evaluacion.nombre} (/$max)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: p.subtitleColor,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: p.titleColor,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: '-',
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 9,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}
