// screens/dashboard/docente/tareas/docente_tarea_detalle_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import '../notas/calificaciones_screen.dart';
import 'crear_evaluacion_ia_screen.dart';
import 'nueva_tarea_screen.dart';
import '../widgets/docente_module_ui.dart';

class DocenteTareaDetalleScreen extends ConsumerStatefulWidget {
  const DocenteTareaDetalleScreen({
    super.key,
    required this.evaluacion,
    required this.materia,
  });

  final Evaluacion evaluacion;
  final MateriaDocenteNotas materia;

  @override
  ConsumerState<DocenteTareaDetalleScreen> createState() => _DocenteTareaDetalleScreenState();
}

class _DocenteTareaDetalleScreenState extends ConsumerState<DocenteTareaDetalleScreen> {
  late Evaluacion _ev;
  bool _actualizandoVisibilidad = false;
  bool _eliminando = false;

  Future<void> _refrescarEvaluacion() async {
    try {
      final evs = await NotasDocenteService.evaluaciones(
        asignacionDocenteId: widget.materia.asignacionId,
        periodoEvaluacionId: widget.materia.periodoEvaluacionId,
      );
      final encontrada = evs.firstWhere((e) => e.id == _ev.id, orElse: () => _ev);
      if (mounted) setState(() => _ev = encontrada);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _ev = widget.evaluacion;
  }

  Future<void> _toggleVisibilidad() async {
    setState(() => _actualizandoVisibilidad = true);
    try {
      final nuevoEstado = !_ev.visibleParaPadres;
      final actualizada = await NotasDocenteService.actualizarEvaluacion(
        _ev.id,
        {'visible_para_padres': nuevoEstado},
      );
      setState(() => _ev = actualizada);
      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nuevoEstado
                  ? 'La tarea ahora es visible para padres y estudiantes.'
                  : 'La tarea se ha ocultado para padres y estudiantes.',
            ),
            backgroundColor: nuevoEstado ? const Color(0xFF16A34A) : Colors.orange.shade800,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cambiar visibilidad: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _actualizandoVisibilidad = false);
    }
  }

  Future<void> _editarTarea() async {
    final bool? modificado;
    if (_ev.esVirtual || _ev.tipo == TipoEvaluacion.examen) {
      modificado = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => CrearEvaluacionIaScreen(
            materia: widget.materia,
            evaluacionExistente: _ev,
          ),
        ),
      );
    } else {
      modificado = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => NuevaTareaScreen(
            materia: widget.materia,
            evaluacionExistente: _ev,
            bloquearDimension: _ev.dimensionCodigo == CodigoDimension.aut,
          ),
        ),
      );
    }
    if (modificado == true) {
      await _refrescarEvaluacion();
      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      ref.invalidate(calificacionesEvaluacionProvider(_ev.id));
    }
  }

  Future<void> _confirmarYEliminar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Eliminar práctica'),
        content: Text(
          '¿Seguro que deseas eliminar "${_ev.nombre}"? Se perderán sus calificaciones y entregas asociadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _eliminando = true);
    try {
      await NotasDocenteService.eliminarEvaluacion(_ev.id);
      ref.invalidate(
        evaluacionesProvider((
          asignacionId: widget.materia.asignacionId,
          periodoEvaluacionId: widget.materia.periodoEvaluacionId,
        )),
      );
      ref.invalidate(misMateriasNotasProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Práctica eliminada'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar práctica: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _eliminando = false);
    }
  }

  void _abrirImagenCompleta(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
          body: Center(
            child: InteractiveViewer(
              child: Image.network(url, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  void _verEntregaModal(EstudianteEntregaItem entrega, CalificacionEstudiante est) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ModalDetalleEntregaEstudiante(
        entrega: entrega,
        estudiante: est,
        evaluacion: _ev,
        onCalificacionGuardada: () {
          ref.invalidate(calificacionesEvaluacionProvider(_ev.id));
          ref.invalidate(entregasEvaluacionProvider(_ev.id));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);
    final dim = _ev.dimensionCodigo ?? CodigoDimension.hac;
    final dimCfg = dimensionesConfig[dim]!;
    final dimColor = Color(dimCfg.colorHex);

    // Calcular estado de plazo
    String plazoTexto = 'Sin fecha límite';
    Color plazoColor = Colors.grey;
    if (_ev.fechaLimite != null) {
      try {
        final limite = DateTime.parse(_ev.fechaLimite!);
        final ahora = DateTime.now();
        final diffDias = limite.difference(ahora).inDays;
        if (limite.isBefore(ahora)) {
          plazoTexto = 'Plazo vencido (${_ev.fechaLimite})';
          plazoColor = const Color(0xFFDC2626);
        } else if (diffDias == 0) {
          plazoTexto = 'Vence hoy (${_ev.fechaLimite})';
          plazoColor = const Color(0xFFF59E0B);
        } else if (diffDias == 1) {
          plazoTexto = 'Vence mañana (${_ev.fechaLimite})';
          plazoColor = primary;
        } else {
          plazoTexto = 'Vence en $diffDias días (${_ev.fechaLimite})';
          plazoColor = const Color(0xFF16A34A);
        }
      } catch (_) {
        plazoTexto = 'Límite: ${_ev.fechaLimite}';
      }
    }

    final p = SelectorHijosPalette.of(context);

    return Scaffold(
      backgroundColor: p.bgColor,
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: p.cardBg,
            border: Border(
              top: BorderSide(
                color: p.isDark
                    ? Colors.white.withValues(alpha: 0.10)
                    : p.accent.withValues(alpha: 0.12),
              ),
            ),
          ),
          child: SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: isDark ? const Color(0xFF141414) : Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CalificacionesScreen(evaluacion: _ev)),
                );
                setState(() {});
              },
              icon: const Icon(Icons.rate_review_rounded),
              label: const Text('Calificar y Revisar Entregas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ),
          ),
        ),
      ),
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Detalle de la Tarea',
                subtitulo: _ev.nombre,
                actions: [
                  IconButton(
                    tooltip: _ev.visibleParaPadres ? 'Ocultar a padres' : 'Publicar a padres',
                    icon: _actualizandoVisibilidad
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: p.accent,
                            ),
                          )
                        : Icon(
                            _ev.visibleParaPadres
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            color: _ev.visibleParaPadres
                                ? const Color(0xFF16A34A)
                                : p.subtitleColor,
                          ),
                    onPressed: _actualizandoVisibilidad || _eliminando
                        ? null
                        : _toggleVisibilidad,
                  ),
                  IconButton(
                    key: const ValueKey('btn_editar_tarea'),
                    tooltip: 'Editar práctica',
                    icon: Icon(Icons.edit_outlined, color: p.accent),
                    onPressed: _eliminando ? null : _editarTarea,
                  ),
                  IconButton(
                    key: const ValueKey('btn_eliminar_tarea'),
                    tooltip: 'Eliminar práctica',
                    icon: _eliminando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.redAccent,
                            ),
                          )
                        : const Icon(
                            Icons.delete_outline_rounded,
                            color: Colors.redAccent,
                          ),
                    onPressed: _eliminando ? null : _confirmarYEliminar,
                  ),
                ],
              ),
              Expanded(
                child: Builder(
        builder: (context) {
          final califsAsync = ref.watch(calificacionesEvaluacionProvider(_ev.id));
          final entregasAsync = _ev.permiteEntregaArchivo
              ? ref.watch(entregasEvaluacionProvider(_ev.id))
              : const AsyncValue.data(<EstudianteEntregaItem>[]);

          final estudiantes = califsAsync.value ?? [];
          final entregas = entregasAsync.value ?? [];
          final entregasMap = {for (final e in entregas) e.matriculaId: e};
          final cargando = califsAsync.isLoading;
          final calificados = estudiantes.where((e) => e.puntajeObtenido != null).length;
          final ausentes = estudiantes.where((e) => e.estaAusente).length;
          final pendientes = estudiantes.length - calificados - ausentes;
          final totalEntregaron = entregas.where((e) => e.tieneEntrega).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            children: [
              // Header Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isDark ? theme.colorScheme.surface : Colors.white,
                  border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: _ev.tipo == TipoEvaluacion.examen
                                ? const Color(0xFF7C3AED).withValues(alpha: 0.15)
                                : primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _ev.tipo == TipoEvaluacion.examen
                                    ? Icons.auto_awesome_rounded
                                    : Icons.assignment_rounded,
                                size: 14,
                                color: _ev.tipo == TipoEvaluacion.examen ? const Color(0xFF7C3AED) : primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _ev.tipo == TipoEvaluacion.examen ? 'EVALUACIÓN VIRTUAL IA' : 'TAREA ESCOLAR',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: _ev.tipo == TipoEvaluacion.examen ? const Color(0xFF7C3AED) : primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: dimColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            dimCfg.label,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: dimColor),
                          ),
                        ),
                        if (_ev.permiteEntregaArchivo)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0288D1).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF0288D1).withValues(alpha: 0.3)),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_upload_rounded, size: 12, color: Color(0xFF0288D1)),
                                SizedBox(width: 4),
                                Text(
                                  'Entrega Plataforma',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF0288D1)),
                                ),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _ev.visibleParaPadres
                                ? const Color(0xFF16A34A).withValues(alpha: 0.12)
                                : Colors.grey.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _ev.visibleParaPadres ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                size: 13,
                                color: _ev.visibleParaPadres ? const Color(0xFF16A34A) : Colors.grey,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _ev.visibleParaPadres ? 'Visible' : 'Oculto',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: _ev.visibleParaPadres ? const Color(0xFF16A34A) : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _ev.nombre,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.materia.materiaNombre} · ${widget.materia.gradoNombre} "${widget.materia.paraleloNombre}"',
                      style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.65)),
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        Icon(Icons.timer_outlined, size: 16, color: plazoColor),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            plazoTexto,
                            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: plazoColor),
                          ),
                        ),
                        if (_ev.fecha != null)
                          Text(
                            'Asignada: ${_ev.fecha}',
                            style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Consigna / Instrucciones
              if (_ev.instrucciones != null && _ev.instrucciones!.trim().isNotEmpty) ...[
                Text('Instrucciones para el estudiante', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: theme.colorScheme.primary)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
                    border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
                  ),
                  child: Text(
                    _ev.instrucciones!,
                    style: const TextStyle(fontSize: 13.5, height: 1.45),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (_ev.descripcion != null && _ev.descripcion!.trim().isNotEmpty) ...[
                Text('Observaciones adicionales', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: theme.colorScheme.primary)),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade50,
                    border: Border.all(color: theme.dividerColor.withValues(alpha: 0.18)),
                  ),
                  child: Text(
                    _ev.descripcion!,
                    style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.grey),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Foto o guía adjunta
              if (_ev.fotoUrl != null && _ev.fotoUrl!.isNotEmpty) ...[
                Text('Guía o Material Adjunto', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: theme.colorScheme.primary)),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _abrirImagenCompleta(_ev.fotoUrl!),
                  child: Container(
                    height: 140,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(_ev.fotoUrl!, fit: BoxFit.cover),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                              ),
                            ),
                          ),
                          const Positioned(
                            bottom: 10,
                            left: 12,
                            child: Row(
                              children: [
                                Icon(Icons.fullscreen_rounded, color: Colors.white, size: 20),
                                SizedBox(width: 6),
                                Text(
                                  'Toca para ver en pantalla completa',
                                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Tarjeta de Cuestionario Virtual con IA
              if (_ev.dimensionCodigo != CodigoDimension.ser &&
                  !(_ev.dimensionCodigo == CodigoDimension.aut &&
                      _ev.tipo != TipoEvaluacion.examen))
                Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: isDark ? const Color(0xFF1E1E24) : const Color(0xFFF5F3FF),
                  border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF7C3AED).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF7C3AED), size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _ev.tipo == TipoEvaluacion.examen
                                    ? 'Cuestionario Virtual Activo'
                                    : 'Modalidad de Cuestionario Virtual',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                              Text(
                                _ev.tipo == TipoEvaluacion.examen
                                    ? 'Preguntas interactivas con autocorrección y temporizador.'
                                    : 'Puedes generar un examen interactivo con Gemini IA para esta materia.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF7C3AED)),
                          foregroundColor: const Color(0xFF7C3AED),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () async {
                          final modificado = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CrearEvaluacionIaScreen(
                                materia: widget.materia,
                                evaluacionExistente: _ev,
                              ),
                            ),
                          );
                          if (modificado == true) {
                            _refrescarEvaluacion();
                          }
                        },
                        icon: const Icon(Icons.edit_note_rounded, size: 18),
                        label: Text(
                          _ev.tipo == TipoEvaluacion.examen
                              ? 'Editar Preguntas y Parámetros con IA ✨'
                              : 'Añadir Cuestionario Virtual con Gemini ✨',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Estado de Entregas y Calificación
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Progreso de Calificación', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: theme.colorScheme.primary)),
                  if (estudiantes.isNotEmpty)
                    Text(
                      '$calificados de ${estudiantes.length} calificados',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: primary),
                    ),
                ],
              ),
              const SizedBox(height: 10),

              if (cargando)
                const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
              else ...[
                // Tarjetas de métricas
                Row(
                  children: [
                    _MetricaCard(
                      label: 'Calificados',
                      valor: '$calificados',
                      color: const Color(0xFF16A34A),
                      icon: Icons.check_circle_rounded,
                    ),
                    const SizedBox(width: 8),
                    _MetricaCard(
                      label: 'Pendientes',
                      valor: '$pendientes',
                      color: const Color(0xFFF59E0B),
                      icon: Icons.schedule_rounded,
                    ),
                    const SizedBox(width: 8),
                    _MetricaCard(
                      label: 'Ausentes',
                      valor: '$ausentes',
                      color: const Color(0xFFDC2626),
                      icon: Icons.person_off_rounded,
                    ),
                    if (_ev.permiteEntregaArchivo) ...[
                      const SizedBox(width: 8),
                      _MetricaCard(
                        label: 'Entregados',
                        valor: '$totalEntregaron',
                        color: const Color(0xFF0288D1),
                        icon: Icons.cloud_done_rounded,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),

                // Lista de estudiantes
                if (estudiantes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(
                      child: Text('No hay estudiantes matriculados en este paralelo.', style: TextStyle(color: Colors.grey)),
                    ),
                  )
                else ...[
                  ...estudiantes.map((est) {
                    final tieneNota = est.puntajeObtenido != null;
                    final entregaEst = entregasMap[est.matriculaId];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: tieneNota
                                ? const Color(0xFF16A34A).withValues(alpha: 0.15)
                                : est.estaAusente
                                    ? Colors.red.withValues(alpha: 0.15)
                                    : theme.colorScheme.onSurface.withValues(alpha: 0.08),
                            child: Text(
                              est.iniciales.isNotEmpty ? est.iniciales : 'E',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: tieneNota
                                    ? const Color(0xFF16A34A)
                                    : est.estaAusente
                                        ? Colors.red
                                        : theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  est.nombreCompleto,
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (est.observacion != null && est.observacion!.isNotEmpty)
                                  Text(
                                    est.observacion!,
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          if (_ev.permiteEntregaArchivo) ...[
                            if (entregaEst != null && entregaEst.tieneEntrega)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => _verEntregaModal(entregaEst, est),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0288D1).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF0288D1).withValues(alpha: 0.3)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.attach_file_rounded, size: 13, color: Color(0xFF0288D1)),
                                        const SizedBox(width: 3),
                                        Text(
                                          entregaEst.archivos.length > 1
                                              ? '${entregaEst.archivos.length} archivos'
                                              : 'Ver entrega',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF0288D1),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text('Sin entrega', style: TextStyle(fontSize: 10, color: Colors.grey)),
                                ),
                              ),
                          ],
                          if (est.estaAusente)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('Ausente', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.red)),
                            )
                          else if (tieneNota)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${est.puntajeObtenido!.toStringAsFixed(0)} / ${_ev.puntajeMaximo.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF16A34A)),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.amber.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Por calificar',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
              const SizedBox(height: 30),
            ],
          );
        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricaCard extends StatelessWidget {
  const _MetricaCard({
    required this.label,
    required this.valor,
    required this.color,
    required this.icon,
  });

  final String label;
  final String valor;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: color.withValues(alpha: 0.09),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(valor, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

/// Modal para revisar los archivos entregados por el estudiante y calificar directamente
class _ModalDetalleEntregaEstudiante extends StatefulWidget {
  const _ModalDetalleEntregaEstudiante({
    required this.entrega,
    required this.estudiante,
    required this.evaluacion,
    required this.onCalificacionGuardada,
  });

  final EstudianteEntregaItem entrega;
  final CalificacionEstudiante estudiante;
  final Evaluacion evaluacion;
  final VoidCallback onCalificacionGuardada;

  @override
  State<_ModalDetalleEntregaEstudiante> createState() => _ModalDetalleEntregaEstudianteState();
}

class _ModalDetalleEntregaEstudianteState extends State<_ModalDetalleEntregaEstudiante> {
  late final TextEditingController _notaCtrl;
  late final TextEditingController _obsCtrl;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _notaCtrl = TextEditingController(
      text: widget.estudiante.puntajeObtenido?.toStringAsFixed(0) ??
          widget.entrega.puntajeObtenido?.toStringAsFixed(0) ??
          '',
    );
    _obsCtrl = TextEditingController(
      text: widget.estudiante.observacion ?? widget.entrega.observacionDocente ?? '',
    );
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrirUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('No se pudo abrir el archivo: $url')),
          );
        }
      }
    }
  }

  Future<void> _guardarCalificacion() async {
    final nota = double.tryParse(_notaCtrl.text.trim());
    if (nota != null && (nota < 0 || nota > widget.evaluacion.puntajeMaximo)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('La nota debe estar entre 0 y ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await NotasDocenteService.registrarMasivo(
        evaluacionId: widget.evaluacion.id,
        registros: [
          RegistroCalificacionItem(
            matriculaId: widget.estudiante.matriculaId,
            puntajeObtenido: nota ?? 0.0,
            estaAusente: false,
            observacion: _obsCtrl.text.trim().isEmpty ? null : _obsCtrl.text.trim(),
          ),
        ],
      );

      widget.onCalificacionGuardada();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calificación guardada con éxito'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar calificación: $e'), backgroundColor: Colors.red),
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
    final primary = theme.colorScheme.primary;

    final tieneArchivos = widget.entrega.tieneEntrega;
    final listaArchivos = widget.entrega.archivos.isNotEmpty
        ? widget.entrega.archivos
        : (widget.entrega.archivoUrl != null
            ? [
                ArchivoAdjuntoEntrega(
                  url: widget.entrega.archivoUrl!,
                  nombre: widget.entrega.archivoNombre ?? 'Archivo adjunto de práctica',
                  tamano: widget.entrega.archivoTamano,
                ),
              ]
            : <ArchivoAdjuntoEntrega>[]);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF15181F) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFF0288D1).withValues(alpha: 0.15),
                  child: const Icon(Icons.cloud_done_rounded, color: Color(0xFF0288D1), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.estudiante.nombreCompleto,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.entrega.fechaEntrega != null
                            ? 'Entregado: ${widget.entrega.fechaEntrega}'
                            : 'Entrega por plataforma',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Comentario del estudiante
                if (widget.entrega.comentarioEstudiante != null &&
                    widget.entrega.comentarioEstudiante!.trim().isNotEmpty) ...[
                  Text(
                    'Comentario del estudiante:',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: primary),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.entrega.comentarioEstudiante!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Archivos adjuntos
                Text(
                  'Archivos de la entrega (${listaArchivos.length}):',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: primary),
                ),
                const SizedBox(height: 8),

                if (!tieneArchivos)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'El estudiante no ha subido archivos todavía.',
                            style: TextStyle(fontSize: 12.5, color: Colors.orange),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...listaArchivos.map((archivo) {
                    final esImg = archivo.esImagen;
                    final esPdf = archivo.esPdf;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white.withValues(alpha: 0.03) : const Color(0xFFF7FAFD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (esPdf ? Colors.red : (esImg ? const Color(0xFF0288D1) : Colors.grey))
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              esPdf
                                  ? Icons.picture_as_pdf_rounded
                                  : (esImg ? Icons.image_rounded : Icons.insert_drive_file_rounded),
                              color: esPdf ? Colors.red : (esImg ? const Color(0xFF0288D1) : Colors.grey),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  archivo.nombre ?? (esPdf ? 'Documento PDF' : 'Archivo adjunto'),
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (archivo.tamano != null)
                                  Text(
                                    '${(archivo.tamano! / 1024).toStringAsFixed(1)} KB',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0288D1),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () => _abrirUrl(archivo.url),
                            icon: const Icon(Icons.open_in_new_rounded, size: 14),
                            label: const Text('Abrir', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    );
                  }),

                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 12),

                // Sección de Calificación Directa
                Row(
                  children: [
                    Icon(Icons.rate_review_rounded, size: 18, color: primary),
                    const SizedBox(width: 8),
                    Text(
                      'Calificar Entrega (Máx. ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts)',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _notaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Nota obtenida',
                          suffixText: '/ ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)}',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _obsCtrl,
                        decoration: InputDecoration(
                          labelText: 'Observación o feedback',
                          hintText: 'Ej. Muy buen trabajo...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _guardando ? null : _guardarCalificacion,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _guardando ? 'Guardando...' : 'Guardar Calificación',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
