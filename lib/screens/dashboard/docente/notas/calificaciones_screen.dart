// screens/dashboard/docente/notas/calificaciones_screen.dart
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../models/notas_docente.dart';
import '../../../../providers/notas_docente_provider.dart';
import '../../../../services/notas_docente_service.dart';
import 'revisar_examen_screen.dart';
import '../widgets/docente_module_ui.dart';

class CalificacionesScreen extends ConsumerStatefulWidget {
  const CalificacionesScreen({super.key, required this.evaluacion});
  final Evaluacion evaluacion;

  @override
  ConsumerState<CalificacionesScreen> createState() =>
      _CalificacionesScreenState();
}

class _CalificacionesScreenState extends ConsumerState<CalificacionesScreen> {
  final _busquedaCtrl = TextEditingController();
  String _busqueda = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(calificacionesProvider.notifier)
          .cargar(widget.evaluacion.id, widget.evaluacion.puntajeMaximo),
    );
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  void _verEntregaModal(
    EstudianteEntregaItem entrega,
    CalificacionEstudiante est,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ModalEntregaCalificacion(
        evaluacion: widget.evaluacion,
        entrega: entrega,
        estudiante: est,
        onNotaGuardada: (nota, obs) {
          ref
              .read(calificacionesProvider.notifier)
              .editarNota(est.matriculaId, puntaje: nota);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(calificacionesProvider);
    final notifier = ref.read(calificacionesProvider.notifier);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFFFACC15) : const Color(0xFF0288D1);

    final entregasAsync = ref.watch(
      entregasEvaluacionProvider(widget.evaluacion.id),
    );
    final entregasMap = {
      for (final e in (entregasAsync.valueOrNull ?? <EstudianteEntregaItem>[]))
        e.matriculaId: e,
    };

    final listaFiltrada = _busqueda.trim().isEmpty
        ? state.lista
        : state.lista
              .where(
                (e) =>
                    '${e.estudianteNombres} ${e.estudianteApellidos} ${e.estudianteCodigo}'
                        .toLowerCase()
                        .contains(_busqueda.toLowerCase()),
              )
              .toList();

    final p = SelectorHijosPalette.of(context);
    final esVirtualOExamen = widget.evaluacion.esVirtual ||
        widget.evaluacion.tipo == TipoEvaluacion.examen;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.evaluacion.nombre,
                subtitulo: 'Calificación de estudiantes',
                actions: esVirtualOExamen
                    ? [
                        IconButton(
                          icon: const Icon(
                            Icons.quiz_rounded,
                            color: Color(0xFFF59E0B),
                          ),
                          tooltip: 'Revisar Examen Virtual',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RevisarExamenScreen(
                                  evaluacion: widget.evaluacion,
                                ),
                              ),
                            );
                          },
                        ),
                      ]
                    : null,
                trailingIcon: esVirtualOExamen ? null : Icons.grading_rounded,
              ),
              Expanded(
                child: state.isLoading
                    ? Center(child: CircularProgressIndicator(color: p.accent))
                    : state.error != null && state.lista.isEmpty
                    ? SelectorHijosStateCard(
                        icon: Icons.cloud_off_rounded,
                        mensaje: state.error!,
                      )
                    : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accent.withValues(
                              alpha: isDark ? 0.35 : 0.25,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline, size: 16, color: accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Puntaje máximo: ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts · ${state.editados} de ${state.lista.length} con nota',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: accent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.evaluacion.permiteEntregaArchivo) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF0288D1,
                            ).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(
                                0xFF0288D1,
                              ).withValues(alpha: 0.3),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.cloud_done_rounded,
                                size: 18,
                                color: Color(0xFF0288D1),
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Práctica con entrega por plataforma. Puedes ver los archivos adjuntos y calificar cada entrega.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0288D1),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (widget.evaluacion.esVirtual ||
                          widget.evaluacion.tipo == TipoEvaluacion.examen) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RevisarExamenScreen(
                                  evaluacion: widget.evaluacion,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFFF59E0B,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(
                                  0xFFF59E0B,
                                ).withValues(alpha: 0.3),
                              ),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.quiz_rounded,
                                  size: 18,
                                  color: Color(0xFFF59E0B),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Esta evaluación es virtual. Toca para inspeccionar intentos y respuestas.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFF59E0B),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: Color(0xFFF59E0B),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: _busquedaCtrl,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Buscar estudiante...',
                          prefixIcon: Icon(Icons.search, size: 20),
                        ),
                        onChanged: (v) => setState(() => _busqueda = v),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: listaFiltrada.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final est = listaFiltrada[i];
                      final edicion = state.ediciones[est.matriculaId];
                      final entregaEst = entregasMap[est.matriculaId];
                      return _FilaCalificacion(
                        numero: i + 1,
                        est: est,
                        entrega: entregaEst,
                        puntajeMaximo: widget.evaluacion.puntajeMaximo,
                        puntajeActual:
                            edicion?.puntajeObtenido ?? est.puntajeObtenido,
                        ausente: edicion?.estaAusente ?? est.estaAusente,
                        onCambiarPuntaje: (v) =>
                            notifier.editarNota(est.matriculaId, puntaje: v),
                        onCambiarAusente: (v) =>
                            notifier.editarNota(est.matriculaId, ausente: v),
                        onVerEntrega:
                            entregaEst != null && entregaEst.tieneEntrega
                            ? () => _verEntregaModal(entregaEst, est)
                            : null,
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: theme.dividerColor.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${state.editados} de ${state.lista.length} con nota',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: isDark
                              ? const Color(0xFF141414)
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: state.isSaving || state.editados == 0
                            ? null
                            : () async {
                                final ok = await notifier.guardar(
                                  widget.evaluacion.id,
                                );
                                if (ok && context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Notas guardadas correctamente',
                                      ),
                                    ),
                                  );
                                } else if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ref
                                                .read(calificacionesProvider)
                                                .error ??
                                            'Error al guardar',
                                      ),
                                    ),
                                  );
                                }
                              },
                        icon: state.isSaving
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: isDark
                                      ? const Color(0xFF141414)
                                      : Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(
                          state.isSaving
                              ? 'Guardando...'
                              : 'Guardar (${state.editados})',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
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
      ),
    );
  }
}

class _FilaCalificacion extends StatefulWidget {
  const _FilaCalificacion({
    required this.numero,
    required this.est,
    this.entrega,
    required this.puntajeMaximo,
    required this.puntajeActual,
    required this.ausente,
    required this.onCambiarPuntaje,
    required this.onCambiarAusente,
    this.onVerEntrega,
  });

  final int numero;
  final CalificacionEstudiante est;
  final EstudianteEntregaItem? entrega;
  final double puntajeMaximo;
  final double? puntajeActual;
  final bool ausente;
  final void Function(double) onCambiarPuntaje;
  final void Function(bool) onCambiarAusente;
  final VoidCallback? onVerEntrega;

  @override
  State<_FilaCalificacion> createState() => _FilaCalificacionState();
}

class _FilaCalificacionState extends State<_FilaCalificacion> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.puntajeActual?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant _FilaCalificacion oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nuevoTexto = widget.ausente
        ? ''
        : (widget.puntajeActual?.toStringAsFixed(1) ?? '');
    if (!_ctrl.selection.isValid && _ctrl.text != nuevoTexto) {
      _ctrl.text = nuevoTexto;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color get _colorEstado {
    if (widget.ausente) return const Color(0xFFEF4444);
    if (widget.puntajeActual == null) return Colors.grey;
    final pct = widget.puntajeActual! / widget.puntajeMaximo;
    if (pct >= 0.51) return const Color(0xFF10B981);
    return const Color(0xFFF59E0B);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _colorEstado;
    final tieneNota = widget.ausente || widget.puntajeActual != null;
    final tieneEntrega = widget.entrega != null && widget.entrega!.tieneEntrega;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tieneNota
              ? color.withValues(alpha: 0.35)
              : theme.dividerColor.withValues(alpha: 0.18),
        ),
        color: tieneNota ? color.withValues(alpha: 0.06) : null,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '${widget.numero}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: tieneNota
                ? color.withValues(alpha: 0.7)
                : Colors.grey.withValues(alpha: 0.5),
            child: Text(
              widget.est.iniciales,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.est.nombreCompleto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                Text(
                  widget.est.estudianteCodigo,
                  style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                ),
              ],
            ),
          ),
          if (tieneEntrega) ...[
            const SizedBox(width: 6),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.onVerEntrega,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0288D1).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF0288D1).withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.attach_file_rounded,
                      size: 14,
                      color: Color(0xFF0288D1),
                    ),
                    SizedBox(width: 2),
                    Text(
                      'Entrega',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0288D1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          SizedBox(
            width: 64,
            child: TextField(
              controller: _ctrl,
              enabled: !widget.ausente,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
                hintText: '—',
                filled: true,
              ),
              onChanged: (v) {
                final parsed = double.tryParse(v.replaceAll(',', '.'));
                if (parsed != null) {
                  final clamped = parsed
                      .clamp(0, widget.puntajeMaximo)
                      .toDouble();
                  widget.onCambiarPuntaje(clamped);
                }
              },
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: 'Ausente',
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => widget.onCambiarAusente(!widget.ausente),
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: widget.ausente
                      ? const Color(0xFFEF4444).withValues(alpha: 0.15)
                      : theme.dividerColor.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_off_outlined,
                  size: 16,
                  color: widget.ausente ? const Color(0xFFEF4444) : Colors.grey,
                ),
              ),
            ),
          ),
          if (widget.est.observacion != null &&
              widget.est.observacion!.trim().isNotEmpty) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Ver reflexión del estudiante',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Row(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Reflexión de ${widget.est.estudianteNombres}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      content: SingleChildScrollView(
                        child: Text(
                          widget.est.observacion!,
                          style: const TextStyle(fontSize: 13.5, height: 1.5),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cerrar'),
                        ),
                      ],
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 16,
                    color: Color(0xFF8B5CF6),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Modal para revisar los archivos de entrega y calificar directamente
class _ModalEntregaCalificacion extends StatefulWidget {
  const _ModalEntregaCalificacion({
    required this.evaluacion,
    required this.entrega,
    required this.estudiante,
    required this.onNotaGuardada,
  });

  final Evaluacion evaluacion;
  final EstudianteEntregaItem entrega;
  final CalificacionEstudiante estudiante;
  final void Function(double nota, String obs) onNotaGuardada;

  @override
  State<_ModalEntregaCalificacion> createState() =>
      _ModalEntregaCalificacionState();
}

class _ModalEntregaCalificacionState extends State<_ModalEntregaCalificacion> {
  late final TextEditingController _notaCtrl;
  late final TextEditingController _obsCtrl;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _notaCtrl = TextEditingController(
      text: widget.estudiante.puntajeObtenido?.toStringAsFixed(1) ?? '',
    );
    _obsCtrl = TextEditingController(text: widget.estudiante.observacion ?? '');
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _abrirUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el archivo')),
        );
      }
    }
  }

  Future<void> _guardarCalificacion() async {
    final notaParsed = double.tryParse(_notaCtrl.text.replaceAll(',', '.'));
    if (notaParsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor ingresa una nota numérica válida'),
        ),
      );
      return;
    }

    if (notaParsed < 0 || notaParsed > widget.evaluacion.puntajeMaximo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'La nota debe estar entre 0 y ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts',
          ),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final obs = _obsCtrl.text.trim();
      await NotasDocenteService.registrarMasivo(
        evaluacionId: widget.evaluacion.id,
        registros: [
          RegistroCalificacionItem(
            matriculaId: widget.estudiante.matriculaId,
            puntajeObtenido: notaParsed,
            estaAusente: false,
            observacion: obs.isEmpty ? null : obs,
          ),
        ],
      );

      widget.onNotaGuardada(notaParsed, obs);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Calificación de la entrega guardada exitosamente'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar calificación: $e'),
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
    final primary = theme.colorScheme.primary;

    final tieneArchivos = widget.entrega.tieneEntrega;
    final listaArchivos = widget.entrega.archivos.isNotEmpty
        ? widget.entrega.archivos
        : (widget.entrega.archivoUrl != null
              ? [
                  ArchivoAdjuntoEntrega(
                    url: widget.entrega.archivoUrl!,
                    nombre:
                        widget.entrega.archivoNombre ??
                        'Archivo adjunto de práctica',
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(
                    0xFF0288D1,
                  ).withValues(alpha: 0.15),
                  child: const Icon(
                    Icons.cloud_done_rounded,
                    color: Color(0xFF0288D1),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.estudiante.nombreCompleto,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        widget.entrega.fechaEntrega != null
                            ? 'Entregado: ${widget.entrega.fechaEntrega}'
                            : 'Entrega por plataforma',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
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
                if (widget.entrega.comentarioEstudiante != null &&
                    widget.entrega.comentarioEstudiante!.trim().isNotEmpty) ...[
                  Text(
                    'Comentario del estudiante:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.entrega.comentarioEstudiante!,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Text(
                  'Archivos de la entrega (${listaArchivos.length}):',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 8),
                if (!tieneArchivos)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.amber.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: Colors.orange),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'El estudiante no ha subido archivos todavía.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.orange,
                            ),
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
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.03)
                            : const Color(0xFFF7FAFD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  (esPdf
                                          ? Colors.red
                                          : (esImg
                                                ? const Color(0xFF0288D1)
                                                : Colors.grey))
                                      .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              esPdf
                                  ? Icons.picture_as_pdf_rounded
                                  : (esImg
                                        ? Icons.image_rounded
                                        : Icons.insert_drive_file_rounded),
                              color: esPdf
                                  ? Colors.red
                                  : (esImg
                                        ? const Color(0xFF0288D1)
                                        : Colors.grey),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  archivo.nombre ??
                                      (esPdf
                                          ? 'Documento PDF'
                                          : 'Archivo adjunto'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (archivo.tamano != null)
                                  Text(
                                    '${(archivo.tamano! / 1024).toStringAsFixed(1)} KB',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF0288D1),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () => _abrirUrl(archivo.url),
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              size: 14,
                            ),
                            label: const Text(
                              'Abrir',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 18),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.rate_review_rounded, size: 18, color: primary),
                    const SizedBox(width: 8),
                    Text(
                      'Calificar Entrega (Máx. ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)} pts)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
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
                          suffixText:
                              '/ ${widget.evaluacion.puntajeMaximo.toStringAsFixed(0)}',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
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
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _guardando ? null : _guardarCalificacion,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _guardando ? 'Guardando...' : 'Guardar Calificación',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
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
