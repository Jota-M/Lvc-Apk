// lib/screens/dashboard/docente/pdc/pdc_detalle_screen.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/pdc.dart';
import '../../../../providers/pdc_provider.dart';
import '../../../../services/pdc_service.dart';
import '../../../../utils/pdf_share_helper.dart';
import '../widgets/docente_module_ui.dart';

/// Visor/Editor de un PDC generado con IA: permite editar objetivo y criterios,
/// regenerar secciones con IA, deshacer, finalizar/reabrir y exportar PDF/Word.
class PdcDetalleScreen extends ConsumerStatefulWidget {
  const PdcDetalleScreen({super.key, required this.pdcId});

  final int pdcId;

  @override
  ConsumerState<PdcDetalleScreen> createState() => _PdcDetalleScreenState();
}

class _PdcDetalleScreenState extends ConsumerState<PdcDetalleScreen> {
  PdcDetalle? _pdc;
  PdcContenido? _contenido;
  int _version = 1;
  bool _dirty = false;
  bool _editedManually = false;
  bool _ocupado = false;

  void _syncFromServer(PdcDetalle doc) {
    _pdc = doc;
    _contenido = doc.contenido;
    _version = doc.version;
    _dirty = false;
  }

  Future<bool> _guardar() async {
    if (_contenido == null) return false;
    setState(() => _ocupado = true);
    try {
      final res = await PdcService.guardarContenido(
        widget.pdcId,
        contenido: _contenido!,
        version: _version,
      );
      if (!mounted) return true;
      setState(() {
        _version = res.version;
        _dirty = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cambios guardados'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return true;
    } on DioException catch (e) {
      if (!mounted) return false;
      final msg = e.response?.statusCode == 409
          ? 'El PDC cambió en otra sesión. Recárgalo para evitar conflictos.'
          : (e.response?.data?['message']?.toString() ?? 'Error al guardar');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
      );
      return false;
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _exportar(String formato) async {
    final doc = _pdc;
    if (doc == null) return;
    if (_dirty) {
      final ok = await _guardar();
      if (!ok) return;
    }
    setState(() => _ocupado = true);
    try {
      final bytes = await PdcService.exportarBytes(doc.id, formato);
      if (!mounted) return;
      final nombre =
          'PDC-${doc.numero}-${doc.gradoNombre}-${doc.materiaNombre}'
              .replaceAll(RegExp(r'\s+'), '_');
      await mostrarOpcionesDescarga(
        context: context,
        bytes: bytes,
        nombreArchivo: nombre,
        extension: formato,
        mimeType: formato == 'pdf'
            ? 'application/pdf'
            : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al exportar ${formato.toUpperCase()}: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _cambiarEstado() async {
    final doc = _pdc;
    if (doc == null) return;
    if (_dirty) {
      final ok = await _guardar();
      if (!ok) return;
    }
    final nuevo = doc.estado == PdcEstado.finalizado
        ? PdcEstado.borrador
        : PdcEstado.finalizado;
    setState(() => _ocupado = true);
    try {
      final updated = await PdcService.cambiarEstado(doc.id, nuevo);
      if (!mounted) return;
      setState(() => _syncFromServer(updated));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevo == PdcEstado.finalizado
                ? 'PDC marcado como finalizado'
                : 'PDC reabierto como borrador',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al cambiar estado: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _deshacer() async {
    final doc = _pdc;
    if (doc == null) return;
    setState(() => _ocupado = true);
    try {
      final updated = await PdcService.deshacer(doc.id);
      if (!mounted) return;
      setState(() {
        _syncFromServer(updated);
        _editedManually = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cambios restaurados'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo deshacer: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _abrirRegenerar() async {
    final doc = _pdc;
    final cont = _contenido;
    if (doc == null || cont == null) return;

    final updated = await showModalBottomSheet<PdcDetalle>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RegenerarPdcSheet(
        pdc: doc,
        totalBloques: cont.bloques.length,
        editedManually: _editedManually,
      ),
    );
    if (updated != null && mounted) {
      setState(() {
        _syncFromServer(updated);
        _editedManually = false;
      });
      ref.invalidate(pdcCuotaProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sección regenerada con IA'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _editarTextoDialog({
    required String titulo,
    required String valorInicial,
    required ValueChanged<String> onGuardar,
  }) {
    final ctrl = TextEditingController(text: valorInicial);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: ctrl,
          minLines: 3,
          maxLines: 8,
          autofocus: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              onGuardar(ctrl.text.trim());
              Navigator.of(ctx).pop();
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    ).then((_) => ctrl.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final detalleAsync = ref.watch(pdcDetalleProvider(widget.pdcId));

    return detalleAsync.when(
      loading: () => Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                const PadreModuleTopBar(
                  titulo: 'Cargando PDC...',
                  trailingIcon: Icons.auto_awesome_rounded,
                ),
                Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: p.bgColor,
        body: SubtleWavesBackdrop(
          child: SafeArea(
            child: Column(
              children: [
                const PadreModuleTopBar(
                  titulo: 'PDC',
                  trailingIcon: Icons.auto_awesome_rounded,
                ),
                Expanded(
                  child: SelectorHijosStateCard(
                    icon: Icons.cloud_off_rounded,
                    mensaje: 'No se pudo cargar el PDC.\n$e',
                    onRetry: () =>
                        ref.invalidate(pdcDetalleProvider(widget.pdcId)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (docServer) {
        if (_pdc == null || _pdc!.id != docServer.id) {
          _syncFromServer(docServer);
        }
        final doc = _pdc!;
        final cont = _contenido!;
        final finalizado = doc.estado == PdcEstado.finalizado;
        final statusColor =
            finalizado ? const Color(0xFF16A34A) : const Color(0xFFD97706);

        return Scaffold(
          backgroundColor: p.bgColor,
          body: SubtleWavesBackdrop(
            child: SafeArea(
              child: Column(
                children: [
                  PadreModuleTopBar(
                    titulo: 'PDC N.º ${doc.numero}',
                    subtitulo: '${doc.materiaNombre} · ${doc.gradoNombre}',
                    actions: [
                      if (!finalizado && _dirty)
                        IconButton(
                          icon: Icon(Icons.save_rounded, color: accentText),
                          tooltip: 'Guardar cambios',
                          onPressed: _ocupado ? null : _guardar,
                        ),
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert_rounded, color: accentText),
                        enabled: !_ocupado,
                        onSelected: (v) {
                          switch (v) {
                            case 'pdf':
                              _exportar('pdf');
                              break;
                            case 'docx':
                              _exportar('docx');
                              break;
                            case 'regenerar':
                              _abrirRegenerar();
                              break;
                            case 'deshacer':
                              _deshacer();
                              break;
                            case 'estado':
                              _cambiarEstado();
                              break;
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'pdf',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.picture_as_pdf_rounded,
                                  color: Color(0xFFEF4444)),
                              title: Text('Exportar PDF'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'docx',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.description_rounded,
                                  color: Color(0xFF0288D1)),
                              title: Text('Exportar Word (.docx)'),
                            ),
                          ),
                          if (!finalizado)
                            const PopupMenuItem(
                              value: 'regenerar',
                              child: ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.auto_awesome_rounded,
                                    color: Color(0xFFEC4899)),
                                title: Text('Regenerar con IA'),
                              ),
                            ),
                          if (!finalizado && doc.puedeDeshacer)
                            const PopupMenuItem(
                              value: 'deshacer',
                              child: ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(Icons.undo_rounded),
                                title: Text('Deshacer último cambio IA'),
                              ),
                            ),
                          PopupMenuItem(
                            value: 'estado',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                finalizado
                                    ? Icons.lock_open_rounded
                                    : Icons.lock_rounded,
                              ),
                              title: Text(
                                finalizado
                                    ? 'Reabrir borrador'
                                    : 'Finalizar PDC',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_ocupado)
                    LinearProgressIndicator(minHeight: 2.5, color: p.accent),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                      children: [
                        // Meta resumen
                        DocenteSurfaceCard(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              DocenteBadgePill(
                                label: doc.estado.etiqueta,
                                color: statusColor,
                                icon: finalizado
                                    ? Icons.check_circle_rounded
                                    : Icons.edit_note_rounded,
                              ),
                              DocenteBadgePill(
                                label: 'T${doc.trimestre} · ${doc.semanas} sem.',
                              ),
                              DocenteBadgePill(
                                label: '${doc.fechaInicio} al ${doc.fechaFin}',
                                icon: Icons.calendar_today_rounded,
                              ),
                              DocenteBadgePill(label: 'v$_version'),
                            ],
                          ),
                        ),

                        // Objetivo holístico de nivel (si existe)
                        if (cont.objetivoHolisticoNivel != null &&
                            cont.objetivoHolisticoNivel!.trim().isNotEmpty)
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Objetivo Holístico de Nivel',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cont.objetivoHolisticoNivel!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: p.subtitleColor,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Objetivo de aprendizaje
                        DocenteSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Objetivo de Aprendizaje',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: p.titleColor,
                                      ),
                                    ),
                                  ),
                                  if (!finalizado)
                                    IconButton(
                                      icon: Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: accentText,
                                      ),
                                      tooltip: 'Editar objetivo',
                                      onPressed: () => _editarTextoDialog(
                                        titulo: 'Objetivo de aprendizaje',
                                        valorInicial: cont.objetivoAprendizaje,
                                        onGuardar: (val) => setState(() {
                                          _contenido = cont.copyWith(
                                            objetivoAprendizaje: val,
                                          );
                                          _dirty = true;
                                          _editedManually = true;
                                        }),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cont.objetivoAprendizaje,
                                style: TextStyle(
                                  fontSize: 13.2,
                                  height: 1.45,
                                  color: p.titleColor,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Bloques / Semanas
                        const SizedBox(height: 4),
                        DocenteSectionHeader(
                          icon: Icons.view_week_rounded,
                          titulo: 'Bloques / Semanas',
                          countLabel: '${cont.bloques.length}',
                        ),
                        const SizedBox(height: 10),
                        for (var i = 0; i < cont.bloques.length; i++)
                          _BloqueCard(
                            index: i,
                            bloque: cont.bloques[i],
                          ),

                        // Criterios de evaluación
                        const SizedBox(height: 6),
                        DocenteSectionHeader(
                          icon: Icons.checklist_rounded,
                          titulo: 'Criterios de evaluación',
                        ),
                        const SizedBox(height: 10),
                        DocenteSurfaceCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _CriterioSeccion(
                                label: 'SER',
                                color: const Color(0xFF10B981),
                                items: cont.criterios.ser,
                                editable: !finalizado,
                                onEdit: () => _editarTextoDialog(
                                  titulo: 'Criterios SER (uno por línea)',
                                  valorInicial: cont.criterios.ser.join('\n'),
                                  onGuardar: (val) => setState(() {
                                    final list = val
                                        .split('\n')
                                        .map((e) => e.trim())
                                        .where((e) => e.isNotEmpty)
                                        .toList();
                                    _contenido = cont.copyWith(
                                      criterios:
                                          cont.criterios.copyWith(ser: list),
                                    );
                                    _dirty = true;
                                    _editedManually = true;
                                  }),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _CriterioSeccion(
                                label: 'SABER',
                                color: const Color(0xFF3B82F6),
                                items: cont.criterios.saber,
                                editable: !finalizado,
                                onEdit: () => _editarTextoDialog(
                                  titulo: 'Criterios SABER (uno por línea)',
                                  valorInicial: cont.criterios.saber.join('\n'),
                                  onGuardar: (val) => setState(() {
                                    final list = val
                                        .split('\n')
                                        .map((e) => e.trim())
                                        .where((e) => e.isNotEmpty)
                                        .toList();
                                    _contenido = cont.copyWith(
                                      criterios:
                                          cont.criterios.copyWith(saber: list),
                                    );
                                    _dirty = true;
                                    _editedManually = true;
                                  }),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _CriterioSeccion(
                                label: 'HACER',
                                color: const Color(0xFFF59E0B),
                                items: cont.criterios.hacer,
                                editable: !finalizado,
                                onEdit: () => _editarTextoDialog(
                                  titulo: 'Criterios HACER (uno por línea)',
                                  valorInicial: cont.criterios.hacer.join('\n'),
                                  onGuardar: (val) => setState(() {
                                    final list = val
                                        .split('\n')
                                        .map((e) => e.trim())
                                        .where((e) => e.isNotEmpty)
                                        .toList();
                                    _contenido = cont.copyWith(
                                      criterios:
                                          cont.criterios.copyWith(hacer: list),
                                    );
                                    _dirty = true;
                                    _editedManually = true;
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Adaptaciones curriculares
                        if (cont.adaptacionesGenerales != null &&
                            cont.adaptacionesGenerales!.trim().isNotEmpty)
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Adaptaciones Curriculares Generales',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cont.adaptacionesGenerales!,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.45,
                                    color: p.subtitleColor,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        if (cont.adaptacionesSignificativas != null &&
                            cont.adaptacionesSignificativas!.isNotEmpty)
                          DocenteSurfaceCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Adaptaciones Significativas',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: p.titleColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...cont.adaptacionesSignificativas!.map(
                                  (a) => Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: p.bgColor,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          a.contenido,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12.8,
                                            color: p.titleColor,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Necesidad: ${a.necesidad}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.subtitleColor,
                                          ),
                                        ),
                                        Text(
                                          'Adaptación: ${a.adaptacion}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.subtitleColor,
                                          ),
                                        ),
                                        Text(
                                          'Criterio: ${a.criterio}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: p.subtitleColor,
                                          ),
                                        ),
                                      ],
                                    ),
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
      },
    );
  }
}

class _BloqueCard extends StatelessWidget {
  const _BloqueCard({required this.index, required this.bloque});

  final int index;
  final PdcBloque bloque;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return DocenteSurfaceCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: index == 0,
          tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 14),
          title: Text(
            bloque.titulo.isNotEmpty ? bloque.titulo : 'Semana ${index + 1}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14,
              color: p.titleColor,
            ),
          ),
          subtitle: bloque.periodos.isNotEmpty
              ? Text(
                  bloque.periodos,
                  style: TextStyle(fontSize: 11.8, color: p.subtitleColor),
                )
              : null,
          children: [
            if (bloque.contenidos.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Contenidos',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: p.isDark ? p.accent : p.accentDark,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              ...bloque.contenidos.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: p.accent)),
                      Expanded(
                        child: Text(
                          c,
                          style: TextStyle(
                            fontSize: 12.6,
                            color: p.titleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            _MomentoRow('Práctica', bloque.momentos.practica),
            _MomentoRow('Teoría', bloque.momentos.teoria),
            _MomentoRow('Valoración', bloque.momentos.valoracion),
            _MomentoRow('Producción', bloque.momentos.produccion),
            if (bloque.recursos.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              _MomentoRow('Recursos', bloque.recursos),
            ],
          ],
        ),
      ),
    );
  }
}

class _MomentoRow extends StatelessWidget {
  const _MomentoRow(this.label, this.texto);
  final String label;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    if (texto.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: p.bgColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.2,
                fontWeight: FontWeight.w800,
                color: p.isDark ? p.accent : p.accentDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              texto,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: p.titleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CriterioSeccion extends StatelessWidget {
  const _CriterioSeccion({
    required this.label,
    required this.color,
    required this.items,
    required this.editable,
    required this.onEdit,
  });

  final String label;
  final Color color;
  final List<String> items;
  final bool editable;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            DocenteBadgePill(label: label, color: color),
            const Spacer(),
            if (editable)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.edit_outlined, size: 17, color: p.subtitleColor),
                onPressed: onEdit,
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (items.isEmpty)
          Text(
            'Sin criterios registrados.',
            style: TextStyle(fontSize: 12, color: p.subtitleColor),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: color)),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        fontSize: 12.8,
                        height: 1.38,
                        color: p.titleColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _RegenerarPdcSheet extends ConsumerStatefulWidget {
  const _RegenerarPdcSheet({
    required this.pdc,
    required this.totalBloques,
    required this.editedManually,
  });

  final PdcDetalle pdc;
  final int totalBloques;
  final bool editedManually;

  @override
  ConsumerState<_RegenerarPdcSheet> createState() => _RegenerarPdcSheetState();
}

class _RegenerarPdcSheetState extends ConsumerState<_RegenerarPdcSheet> {
  final _restriccionCtrl = TextEditingController();
  PdcAlcanceRegenerar _alcance = PdcAlcanceRegenerar.criterios;
  int _indiceSemana = 0;
  bool _regenerando = false;

  @override
  void dispose() {
    _restriccionCtrl.dispose();
    super.dispose();
  }

  Future<void> _ejecutar() async {
    if (_alcance == PdcAlcanceRegenerar.todo && widget.editedManually) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Sobrescribir ediciones?'),
          content: const Text(
            'Regenerar todo el PDC reemplazará tus cambios manuales actuales.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Regenerar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }

    setState(() => _regenerando = true);
    try {
      final updated = await PdcService.regenerar(
        widget.pdc.id,
        alcance: _alcance,
        indiceSemana:
            _alcance == PdcAlcanceRegenerar.semana ? _indiceSemana : null,
        restriccion: _restriccionCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(updated);
    } on DioException catch (e) {
      if (mounted) {
        final msg = e.response?.data?['message']?.toString() ??
            'Error al regenerar con IA';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al regenerar con IA: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _regenerando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final cuotaAsync = ref.watch(pdcCuotaProvider);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: p.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Regenerar con IA',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: p.titleColor,
                  ),
                ),
                if (cuotaAsync.valueOrNull != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${cuotaAsync.valueOrNull!.restantes} generaciones disponibles',
                      style: TextStyle(fontSize: 12, color: p.subtitleColor),
                    ),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: PdcAlcanceRegenerar.values
                      .map(
                        (a) => PadreFilterPill(
                          label: a.etiqueta,
                          selected: _alcance == a,
                          onTap: () => setState(() => _alcance = a),
                        ),
                      )
                      .toList(),
                ),
                if (_alcance == PdcAlcanceRegenerar.semana &&
                    widget.totalBloques > 0) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _indiceSemana,
                    dropdownColor: p.cardBg,
                    decoration: InputDecoration(
                      labelText: 'Semana a regenerar',
                      filled: true,
                      fillColor: p.bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: List.generate(
                      widget.totalBloques,
                      (i) => DropdownMenuItem(
                        value: i,
                        child: Text(
                          'Semana ${i + 1}',
                          style: TextStyle(color: p.titleColor),
                        ),
                      ),
                    ),
                    onChanged: (v) =>
                        setState(() => _indiceSemana = v ?? 0),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: _restriccionCtrl,
                  minLines: 2,
                  maxLines: 4,
                  style: TextStyle(color: p.titleColor),
                  decoration: InputDecoration(
                    labelText: 'Instrucción adicional (opcional)',
                    hintText: 'Ej: Hacerlo más práctico y conciso...',
                    filled: true,
                    fillColor: p.bgColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEC4899),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _regenerando ? null : _ejecutar,
                    icon: _regenerando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome_rounded, size: 18),
                    label: Text(
                      _regenerando ? 'Regenerando...' : 'Regenerar',
                      style: const TextStyle(fontWeight: FontWeight.w800),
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
