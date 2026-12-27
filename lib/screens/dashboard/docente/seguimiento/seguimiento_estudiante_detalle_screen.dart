// lib/screens/dashboard/docente/seguimiento/seguimiento_estudiante_detalle_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/asistencia_docente.dart';
import '../../../../models/seguimiento_docente.dart';
import '../../../../providers/seguimiento_docente_provider.dart';
import '../../../../services/seguimiento_docente_service.dart';
import '../widgets/docente_module_ui.dart';

const _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String _fechaCorta(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_meses[d.month - 1]} ${d.year}';

Color _parseHex(String? hex, Color fallback) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  final clean = hex.trim().replaceAll('#', '');
  final value = int.tryParse(clean.length == 6 ? 'FF$clean' : clean, radix: 16);
  return value != null ? Color(value) : fallback;
}

Color _colorNivel(NivelRelevancia nivel) {
  switch (nivel) {
    case NivelRelevancia.urgente:
      return const Color(0xFFDC2626);
    case NivelRelevancia.requiereAtencion:
      return const Color(0xFFD97706);
    case NivelRelevancia.informativo:
      return const Color(0xFF2563EB);
  }
}

IconData _iconNivel(NivelRelevancia nivel) {
  switch (nivel) {
    case NivelRelevancia.urgente:
      return Icons.error_rounded;
    case NivelRelevancia.requiereAtencion:
      return Icons.warning_amber_rounded;
    case NivelRelevancia.informativo:
      return Icons.info_outline_rounded;
  }
}

/// Historial cronológico de observaciones de un estudiante con acciones para
/// crear nueva observación (con plantillas rápidas), cambiar visibilidad,
/// notificar por WhatsApp y eliminar.
class SeguimientoEstudianteDetalleScreen extends ConsumerStatefulWidget {
  const SeguimientoEstudianteDetalleScreen({
    super.key,
    required this.estudiante,
    required this.asignacion,
  });

  final ResumenEstudianteAsignacion estudiante;
  final AsignacionDocente asignacion;

  @override
  ConsumerState<SeguimientoEstudianteDetalleScreen> createState() =>
      _SeguimientoEstudianteDetalleScreenState();
}

class _SeguimientoEstudianteDetalleScreenState
    extends ConsumerState<SeguimientoEstudianteDetalleScreen> {
  NivelRelevancia? _filtroNivel;
  int? _procesandoId;

  LineaTiempoParams get _timelineParams => LineaTiempoParams(
        matriculaId: widget.estudiante.matriculaId,
        periodoAcademicoId: widget.asignacion.periodoAcademicoId,
      );

  ResumenAsignacionParams get _resumenParams => ResumenAsignacionParams(
        asignacionDocenteId: widget.asignacion.asignacionId,
        periodoAcademicoId: widget.asignacion.periodoAcademicoId,
      );

  void _refrescarTodo() {
    ref.invalidate(lineaTiempoEstudianteProvider(_timelineParams));
    ref.invalidate(resumenSeguimientoAsignacionProvider(_resumenParams));
  }

  Future<void> _cambiarVisibilidad(LineaTiempoItem item) async {
    setState(() => _procesandoId = item.observacionId);
    try {
      await SeguimientoDocenteService.cambiarVisibilidad(
        item.observacionId,
        visibleParaPadre: !item.visibleParaPadre,
      );
      _refrescarTodo();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !item.visibleParaPadre
                ? 'Observación publicada al padre de familia'
                : 'Observación marcada como nota interna',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo cambiar la visibilidad: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  Future<void> _confirmarEliminar(LineaTiempoItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar observación?'),
        content: const Text(
          'Esta observación dejará de estar visible en el seguimiento del estudiante.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _procesandoId = item.observacionId);
    try {
      await SeguimientoDocenteService.eliminar(item.observacionId);
      _refrescarTodo();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Observación eliminada'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _procesandoId = null);
    }
  }

  Future<void> _abrirNuevaObservacion() async {
    final creada = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NuevaObservacionSheet(
        estudiante: widget.estudiante,
        asignacion: widget.asignacion,
      ),
    );
    if (creada != null && mounted) {
      _refrescarTodo();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(creada),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _abrirWhatsAppSheet(LineaTiempoItem item) async {
    final enviado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NotificarWhatsAppSheet(
        observacion: item,
        estudiante: widget.estudiante,
      ),
    );
    if (enviado == true && mounted) {
      _refrescarTodo();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final timelineAsync =
        ref.watch(lineaTiempoEstudianteProvider(_timelineParams));

    return Scaffold(
      backgroundColor: p.bgColor,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.isDark ? Colors.black : Colors.white,
        onPressed: _abrirNuevaObservacion,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nueva Observación',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: widget.estudiante.nombreCompleto,
                subtitulo:
                    '${widget.estudiante.estudianteCodigo} · ${widget.asignacion.materiaNombre}',
                trailingIcon: Icons.psychology_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async => _refrescarTodo(),
                  child: timelineAsync.when(
                    loading: () => Center(
                      child: CircularProgressIndicator(color: p.accent),
                    ),
                    error: (e, _) => DocentePullToRefreshState(
                      icon: Icons.cloud_off_rounded,
                      mensaje: 'No se pudo cargar el historial.\n$e',
                      onRetry: _refrescarTodo,
                    ),
                    data: (observaciones) {
                      final filtradas = _filtroNivel == null
                          ? observaciones
                          : observaciones
                              .where((o) => o.nivelRelevancia == _filtroNivel)
                              .toList();

                      final cntUrg = observaciones
                          .where((o) =>
                              o.nivelRelevancia == NivelRelevancia.urgente)
                          .length;
                      final cntAt = observaciones
                          .where((o) =>
                              o.nivelRelevancia ==
                              NivelRelevancia.requiereAtencion)
                          .length;
                      final cntInfo = observaciones
                          .where((o) =>
                              o.nivelRelevancia == NivelRelevancia.informativo)
                          .length;

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        children: [
                          SizedBox(
                            height: 38,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                PadreFilterPill(
                                  label: 'Todas (${observaciones.length})',
                                  selected: _filtroNivel == null,
                                  onTap: () =>
                                      setState(() => _filtroNivel = null),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Urgente ($cntUrg)',
                                  activeColor: const Color(0xFFDC2626),
                                  selected:
                                      _filtroNivel == NivelRelevancia.urgente,
                                  onTap: () => setState(
                                    () =>
                                        _filtroNivel = NivelRelevancia.urgente,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Atención ($cntAt)',
                                  activeColor: const Color(0xFFD97706),
                                  selected: _filtroNivel ==
                                      NivelRelevancia.requiereAtencion,
                                  onTap: () => setState(
                                    () => _filtroNivel =
                                        NivelRelevancia.requiereAtencion,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                PadreFilterPill(
                                  label: 'Informativo ($cntInfo)',
                                  activeColor: const Color(0xFF2563EB),
                                  selected: _filtroNivel ==
                                      NivelRelevancia.informativo,
                                  onTap: () => setState(
                                    () => _filtroNivel =
                                        NivelRelevancia.informativo,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          DocenteSectionHeader(
                            icon: Icons.history_rounded,
                            titulo: 'Observaciones',
                            countLabel: '${filtradas.length}',
                          ),
                          const SizedBox(height: 12),
                          if (filtradas.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: SelectorHijosStateCard(
                                icon: Icons.note_add_outlined,
                                mensaje: observaciones.isEmpty
                                    ? 'Este estudiante aún no tiene observaciones.\nTocá "Nueva Observación" para registrar una.'
                                    : 'No hay observaciones con el nivel seleccionado.',
                              ),
                            )
                          else
                            ...filtradas.map(
                              (item) => _ObservacionTimelineCard(
                                item: item,
                                ocupado: _procesandoId == item.observacionId,
                                onWhatsApp: () => _abrirWhatsAppSheet(item),
                                onToggleVisibilidad: () =>
                                    _cambiarVisibilidad(item),
                                onEliminar: () => _confirmarEliminar(item),
                              ),
                            ),
                        ],
                      );
                    },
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

class _ObservacionTimelineCard extends StatelessWidget {
  const _ObservacionTimelineCard({
    required this.item,
    required this.ocupado,
    required this.onWhatsApp,
    required this.onToggleVisibilidad,
    required this.onEliminar,
  });

  final LineaTiempoItem item;
  final bool ocupado;
  final VoidCallback onWhatsApp;
  final VoidCallback onToggleVisibilidad;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final nivelColor = _colorNivel(item.nivelRelevancia);
    final catColor = _parseHex(item.categoriaColor, p.accent);
    const waGreen = Color(0xFF16A34A);

    return DocenteSurfaceCard(
      highlighted: item.nivelRelevancia != NivelRelevancia.informativo,
      accentOverride: item.nivelRelevancia != NivelRelevancia.informativo
          ? nivelColor
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              DocenteBadgePill(
                label: item.categoriaNombre,
                color: catColor,
              ),
              DocenteBadgePill(
                label: item.nivelRelevancia.etiqueta,
                color: nivelColor,
                icon: _iconNivel(item.nivelRelevancia),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.descripcion,
            style: TextStyle(
              fontSize: 13.8,
              height: 1.45,
              color: p.titleColor,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 12.5,
                    color: p.subtitleColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _fechaCorta(item.fechaOcurrencia),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: p.subtitleColor,
                    ),
                  ),
                ],
              ),
              if (item.materiaNombre != null &&
                  item.materiaNombre!.trim().isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 13,
                      color: p.subtitleColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.materiaNombre!,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (!item.visibleParaPadre)
                const DocenteBadgePill(
                  label: 'Nota interna',
                  color: Colors.grey,
                  icon: Icons.visibility_off_rounded,
                )
              else if (item.acuseLeido)
                const DocenteBadgePill(
                  label: 'Leído por el padre',
                  color: waGreen,
                  icon: Icons.check_circle_rounded,
                )
              else
                const DocenteBadgePill(
                  label: 'Pendiente de lectura',
                  color: Color(0xFF7C3AED),
                  icon: Icons.schedule_rounded,
                ),
              if (item.notificadoWhatsapp)
                DocenteBadgePill(
                  label: item.totalEnviosWhatsapp > 1
                      ? 'WhatsApp (${item.totalEnviosWhatsapp})'
                      : 'WhatsApp enviado',
                  color: waGreen,
                  icon: Icons.chat_rounded,
                ),
            ],
          ),
          if (item.comentarioPadre != null &&
              item.comentarioPadre!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: waGreen.withValues(alpha: p.isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: waGreen.withValues(alpha: 0.25),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Respuesta del tutor',
                    style: TextStyle(
                      fontSize: 10.8,
                      fontWeight: FontWeight.w800,
                      color: p.isDark
                          ? Color.lerp(waGreen, Colors.white, 0.28)!
                          : const Color(0xFF15803D),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.comentarioPadre!,
                    style: TextStyle(
                      fontSize: 12.2,
                      color: p.titleColor,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: p.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : p.accent.withValues(alpha: 0.10),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: waGreen,
                ),
                onPressed: ocupado ? null : onWhatsApp,
                icon: const Icon(Icons.chat_rounded, size: 16),
                label: Text(
                  item.notificadoWhatsapp ? 'Reenviar' : 'WhatsApp',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: item.visibleParaPadre
                    ? 'Ocultar al padre'
                    : 'Publicar al padre',
                onPressed: ocupado ? null : onToggleVisibilidad,
                icon: Icon(
                  item.visibleParaPadre
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  size: 19,
                  color: item.visibleParaPadre ? waGreen : p.subtitleColor,
                ),
              ),
              IconButton(
                tooltip: 'Eliminar observación',
                onPressed: ocupado ? null : onEliminar,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 19,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// MODAL: NUEVA OBSERVACIÓN (con plantillas rápidas y opción WhatsApp)
// ═════════════════════════════════════════════════════════════════════════════

class _NuevaObservacionSheet extends ConsumerStatefulWidget {
  const _NuevaObservacionSheet({
    required this.estudiante,
    required this.asignacion,
  });

  final ResumenEstudianteAsignacion estudiante;
  final AsignacionDocente asignacion;

  @override
  ConsumerState<_NuevaObservacionSheet> createState() =>
      _NuevaObservacionSheetState();
}

class _NuevaObservacionSheetState
    extends ConsumerState<_NuevaObservacionSheet> {
  final _descCtrl = TextEditingController();
  int? _categoriaId;
  int? _plantillaId;
  NivelRelevancia _nivel = NivelRelevancia.informativo;
  DateTime _fecha = DateTime.now();
  bool _visiblePadre = false;
  bool _notificarWhatsApp = false;
  bool _mostrarPlantillas = false;
  bool _guardando = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(hoy.year - 1),
      lastDate: hoy,
      locale: const Locale('es', 'BO'),
    );
    if (elegida != null) {
      setState(() => _fecha = elegida);
    }
  }

  Future<void> _guardar() async {
    if (_categoriaId == null || _descCtrl.text.trim().isEmpty) return;
    setState(() => _guardando = true);
    try {
      final fechaIso =
          '${_fecha.year.toString().padLeft(4, '0')}-${_fecha.month.toString().padLeft(2, '0')}-${_fecha.day.toString().padLeft(2, '0')}';
      final res = await SeguimientoDocenteService.crear(
        CrearObservacionDto(
          matriculaId: widget.estudiante.matriculaId,
          asignacionDocenteId: widget.asignacion.asignacionId,
          periodoAcademicoId: widget.asignacion.periodoAcademicoId,
          categoriaObservacionId: _categoriaId!,
          nivelRelevancia: _nivel,
          descripcion: _descCtrl.text.trim(),
          fechaOcurrencia: fechaIso,
          plantillaId: _plantillaId,
          visibleParaPadre: _visiblePadre || _notificarWhatsApp,
          notificarWhatsapp: _notificarWhatsApp,
        ),
      );
      if (mounted) Navigator.of(context).pop(res.message);
    } on DioException catch (e) {
      final msg = e.response?.data?['message']?.toString() ??
          'Error al registrar observación';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al registrar observación: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    const waGreen = Color(0xFF16A34A);

    final categoriasAsync = ref.watch(categoriasObservacionProvider);
    final plantillasAsync = ref.watch(plantillasObservacionProvider);
    final padresAsync =
        ref.watch(padresWhatsAppProvider(widget.estudiante.matriculaId));

    final categorias = categoriasAsync.valueOrNull ?? [];
    final todasPlantillas = plantillasAsync.valueOrNull ?? [];
    final plantillasCat = _categoriaId == null
        ? const <PlantillaObservacion>[]
        : todasPlantillas
            .where((pl) => pl.categoriaObservacionId == _categoriaId)
            .toList();
    final padresWa = (padresAsync.valueOrNull ?? [])
        .where((pa) => pa.puedeNotificar)
        .toList();
    final puedeWa = padresWa.isNotEmpty;
    final valido = _categoriaId != null && _descCtrl.text.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.90,
        ),
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.16),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.subtitleColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const DocenteIconBox(
                      icon: Icons.note_add_rounded,
                      color: Color(0xFF8B5CF6),
                      size: 40,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Nueva Observación',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: p.titleColor,
                            ),
                          ),
                          Text(
                            widget.estudiante.nombreCompleto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.subtitleColor),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Categoría
                if (categoriasAsync.isLoading)
                  const LinearProgressIndicator()
                else
                  DropdownButtonFormField<int>(
                    initialValue: _categoriaId,
                    isExpanded: true,
                    dropdownColor: p.cardBg,
                    decoration: InputDecoration(
                      labelText: 'Categoría *',
                      filled: true,
                      fillColor: p.bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: categorias
                        .map(
                          (cat) => DropdownMenuItem<int>(
                            value: cat.id,
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _parseHex(cat.color, p.accent),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    cat.nombre,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: p.titleColor),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() {
                      _categoriaId = v;
                      _plantillaId = null;
                      _mostrarPlantillas = false;
                    }),
                  ),

                // Plantillas rápidas
                if (plantillasCat.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: accentText,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                    ),
                    onPressed: () => setState(
                      () => _mostrarPlantillas = !_mostrarPlantillas,
                    ),
                    icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                    label: Text(
                      _mostrarPlantillas
                          ? 'Ocultar plantillas'
                          : 'Usar plantilla rápida (${plantillasCat.length})',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_mostrarPlantillas)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 160),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: p.bgColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: p.accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: plantillasCat.length,
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          color: p.subtitleColor.withValues(alpha: 0.12),
                        ),
                        itemBuilder: (_, i) {
                          final pl = plantillasCat[i];
                          return ListTile(
                            dense: true,
                            leading: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: _colorNivel(pl.nivelRelevancia),
                                shape: BoxShape.circle,
                              ),
                            ),
                            title: Text(
                              pl.texto,
                              style: TextStyle(
                                fontSize: 12.2,
                                color: p.titleColor,
                              ),
                            ),
                            onTap: () => setState(() {
                              _descCtrl.text = pl.texto;
                              _nivel = pl.nivelRelevancia;
                              _plantillaId = pl.id;
                              _mostrarPlantillas = false;
                            }),
                          );
                        },
                      ),
                    ),
                ],
                const SizedBox(height: 12),

                // Descripción
                TextField(
                  controller: _descCtrl,
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                  style: TextStyle(color: p.titleColor, fontSize: 13.8),
                  decoration: InputDecoration(
                    labelText: 'Observación *',
                    hintText: 'Describí la situación con detalle...',
                    filled: true,
                    fillColor: p.bgColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Nivel de relevancia
                Text(
                  'Nivel de relevancia',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.subtitleColor,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: NivelRelevancia.values
                      .map(
                        (n) => PadreFilterPill(
                          label: n.etiqueta,
                          icon: _iconNivel(n),
                          activeColor: _colorNivel(n),
                          selected: _nivel == n,
                          onTap: () => setState(() => _nivel = n),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),

                // Fecha
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _elegirFecha,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: p.bgColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: p.subtitleColor.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 16,
                          color: accentText,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Fecha del hecho: ${_fechaCorta(_fecha)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: p.titleColor,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.edit_calendar_outlined,
                          size: 18,
                          color: accentText,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Visible para el padre
                Container(
                  decoration: BoxDecoration(
                    color: _visiblePadre
                        ? waGreen.withValues(alpha: p.isDark ? 0.14 : 0.08)
                        : p.bgColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _visiblePadre
                          ? waGreen.withValues(alpha: 0.5)
                          : p.subtitleColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: SwitchListTile(
                    dense: true,
                    activeThumbColor: waGreen,
                    value: _visiblePadre,
                    onChanged: (v) => setState(() {
                      _visiblePadre = v;
                      if (!v) _notificarWhatsApp = false;
                    }),
                    title: Text(
                      _visiblePadre
                          ? 'Visible para el padre'
                          : 'Nota interna',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: p.titleColor,
                      ),
                    ),
                    subtitle: Text(
                      _visiblePadre
                          ? 'El tutor podrá verla en la app y acusar recibo.'
                          : 'Solo visible para el equipo docente.',
                      style: TextStyle(fontSize: 11.5, color: p.subtitleColor),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Notificar por WhatsApp
                Container(
                  decoration: BoxDecoration(
                    color: _notificarWhatsApp
                        ? waGreen.withValues(alpha: p.isDark ? 0.18 : 0.11)
                        : p.bgColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _notificarWhatsApp
                          ? waGreen.withValues(alpha: 0.6)
                          : p.subtitleColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: SwitchListTile(
                    dense: true,
                    activeThumbColor: waGreen,
                    value: _notificarWhatsApp,
                    onChanged: puedeWa
                        ? (v) => setState(() {
                              _notificarWhatsApp = v;
                              if (v) _visiblePadre = true;
                            })
                        : null,
                    title: Text(
                      'Notificar por WhatsApp',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: puedeWa ? p.titleColor : p.subtitleColor,
                      ),
                    ),
                    subtitle: Text(
                      padresAsync.isLoading
                          ? 'Verificando tutores con WhatsApp...'
                          : puedeWa
                              ? '${padresWa.length} tutor${padresWa.length == 1 ? '' : 'es'} con número válido'
                              : 'Sin tutores con número de WhatsApp válido',
                      style: TextStyle(fontSize: 11.5, color: p.subtitleColor),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Botón guardar
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _notificarWhatsApp ? waGreen : p.accent,
                      foregroundColor: _notificarWhatsApp
                          ? Colors.white
                          : (p.isDark ? Colors.black : Colors.white),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: (!valido || _guardando) ? null : _guardar,
                    icon: _guardando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            _notificarWhatsApp
                                ? Icons.chat_rounded
                                : Icons.save_rounded,
                            size: 19,
                          ),
                    label: Text(
                      _guardando
                          ? 'Guardando...'
                          : (_notificarWhatsApp
                              ? 'Guardar y notificar'
                              : 'Guardar observación'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// MODAL: NOTIFICAR OBSERVACIÓN EXISTENTE POR WHATSAPP
// ═════════════════════════════════════════════════════════════════════════════

class _NotificarWhatsAppSheet extends ConsumerStatefulWidget {
  const _NotificarWhatsAppSheet({
    required this.observacion,
    required this.estudiante,
  });

  final LineaTiempoItem observacion;
  final ResumenEstudianteAsignacion estudiante;

  @override
  ConsumerState<_NotificarWhatsAppSheet> createState() =>
      _NotificarWhatsAppSheetState();
}

class _NotificarWhatsAppSheetState
    extends ConsumerState<_NotificarWhatsAppSheet> {
  final _notaCtrl = TextEditingController();
  final Set<int> _seleccionados = {};
  bool _inicializado = false;
  bool _publicarPadre = true;
  bool _enviando = false;
  ResultadoNotificacionWhatsApp? _resultado;

  @override
  void initState() {
    super.initState();
    _publicarPadre = !widget.observacion.visibleParaPadre;
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_seleccionados.isEmpty) return;
    setState(() => _enviando = true);
    try {
      final res = await SeguimientoDocenteService.notificarWhatsApp(
        widget.observacion.observacionId,
        padreIds: _seleccionados.toList(),
        mensajeAdicional: _notaCtrl.text.trim(),
        publicarParaPadre: !widget.observacion.visibleParaPadre
            ? _publicarPadre
            : false,
      );
      if (mounted) {
        setState(() => _resultado = res);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar por WhatsApp: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    const waGreen = Color(0xFF16A34A);
    final padresAsync =
        ref.watch(padresWhatsAppProvider(widget.estudiante.matriculaId));

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: waGreen.withValues(alpha: 0.35)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.subtitleColor.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const DocenteIconBox(
                      icon: Icons.chat_rounded,
                      color: waGreen,
                      size: 40,
                      iconSize: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notificar por WhatsApp',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: p.titleColor,
                            ),
                          ),
                          Text(
                            widget.estudiante.nombreCompleto,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: p.subtitleColor),
                      onPressed: _enviando
                          ? null
                          : () => Navigator.of(context).pop(
                                _resultado?.success == true,
                              ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_resultado != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_resultado!.success && _resultado!.fallidos == 0
                              ? waGreen
                              : const Color(0xFFD97706))
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _resultado!.message,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: p.titleColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._resultado!.resultados.map(
                    (r) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        r.success
                            ? Icons.check_circle_rounded
                            : Icons.error_rounded,
                        color:
                            r.success ? waGreen : const Color(0xFFDC2626),
                      ),
                      title: Text(
                        r.nombreCompleto,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: p.titleColor,
                        ),
                      ),
                      subtitle: Text(
                        '+${r.celular}${r.error != null ? ' — ${r.error}' : ''}',
                        style: TextStyle(color: p.subtitleColor, fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_resultado!.success),
                      child: const Text('Cerrar'),
                    ),
                  ),
                ] else
                  padresAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(color: waGreen),
                      ),
                    ),
                    error: (e, _) => Text(
                      'No se pudieron cargar los tutores: $e',
                      style: const TextStyle(color: Color(0xFFDC2626)),
                    ),
                    data: (padres) {
                      final notificables =
                          padres.where((pa) => pa.puedeNotificar).toList();
                      if (!_inicializado && notificables.isNotEmpty) {
                        _inicializado = true;
                        final prefs = notificables
                            .where((pa) => pa.recibeNotificaciones)
                            .map((pa) => pa.padreId)
                            .toList();
                        _seleccionados.addAll(
                          prefs.isNotEmpty
                              ? prefs
                              : notificables.map((pa) => pa.padreId),
                        );
                      }

                      if (notificables.isEmpty) {
                        return const SelectorHijosStateCard(
                          icon: Icons.phone_disabled_rounded,
                          mensaje:
                              'Ningún tutor tiene un número válido para WhatsApp.',
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...padres.map((pa) {
                            final checked =
                                _seleccionados.contains(pa.padreId);
                            return CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeColor: waGreen,
                              value: checked && pa.puedeNotificar,
                              onChanged: pa.puedeNotificar
                                  ? (v) => setState(() {
                                        if (v == true) {
                                          _seleccionados.add(pa.padreId);
                                        } else {
                                          _seleccionados.remove(pa.padreId);
                                        }
                                      })
                                  : null,
                              title: Text(
                                pa.nombreCompleto,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: pa.puedeNotificar
                                      ? p.titleColor
                                      : p.subtitleColor,
                                ),
                              ),
                              subtitle: Text(
                                pa.puedeNotificar
                                    ? '+${pa.numeroNormalizado}'
                                    : 'Sin número válido',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: pa.puedeNotificar
                                      ? p.subtitleColor
                                      : const Color(0xFFDC2626),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _notaCtrl,
                            minLines: 2,
                            maxLines: 3,
                            style: TextStyle(color: p.titleColor),
                            decoration: InputDecoration(
                              labelText: 'Nota adicional (opcional)',
                              hintText: 'Ej: Favor comunicarse con dirección...',
                              filled: true,
                              fillColor: p.bgColor,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          if (!widget.observacion.visibleParaPadre) ...[
                            const SizedBox(height: 8),
                            SwitchListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: waGreen,
                              value: _publicarPadre,
                              onChanged: (v) =>
                                  setState(() => _publicarPadre = v),
                              title: Text(
                                'Publicar también en el portal del padre',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.titleColor,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: waGreen,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: (_seleccionados.isEmpty || _enviando)
                                  ? null
                                  : _enviar,
                              icon: _enviando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded, size: 18),
                              label: Text(
                                _enviando
                                    ? 'Enviando...'
                                    : 'Enviar por WhatsApp',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
