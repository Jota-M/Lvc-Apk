// lib/screens/dashboard/docente/pdc/pdc_list_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../../models/pdc.dart';
import '../../../../providers/pdc_provider.dart';
import '../../../../services/pdc_service.dart';
import '../../../../utils/pdf_share_helper.dart';
import '../widgets/docente_module_ui.dart';
import 'pdc_detalle_screen.dart';
import 'pdc_nuevo_screen.dart';

/// Listado principal del módulo PDC (Plan de Desarrollo Curricular con IA).
class PdcListScreen extends ConsumerStatefulWidget {
  const PdcListScreen({super.key});

  @override
  ConsumerState<PdcListScreen> createState() => _PdcListScreenState();
}

class _PdcListScreenState extends ConsumerState<PdcListScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  PdcEstado? _estado;
  int? _trimestre;
  int _page = 1;
  bool _ocupado = false;

  PdcListarParams get _params => PdcListarParams(
        page: _page,
        limit: 20,
        trimestre: _trimestre,
        estado: _estado,
        q: _query.trim().isEmpty ? null : _query.trim(),
      );

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() {
        _query = val;
        _page = 1;
      });
    });
  }

  void _refrescar() {
    ref.invalidate(pdcListaProvider(_params));
    ref.invalidate(pdcCuotaProvider);
  }

  Future<void> _descargar(PdcResumen pdc, String formato) async {
    setState(() => _ocupado = true);
    try {
      final bytes = await PdcService.exportarBytes(pdc.id, formato);
      if (!mounted) return;
      final nombre =
          'PDC-${pdc.numero}-${pdc.gradoNombre}-${pdc.materiaNombre}'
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

  Future<void> _duplicar(PdcResumen pdc) async {
    setState(() => _ocupado = true);
    try {
      final copia = await PdcService.duplicar(pdc.id);
      _refrescar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDC duplicado (N.º ${copia.numero})'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo duplicar el PDC: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _confirmarEliminar(PdcResumen pdc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar PDC?'),
        content: Text(
          'Se eliminará "PDC N.º ${pdc.numero} · ${pdc.materiaNombre}". Esta acción no se puede deshacer.',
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

    setState(() => _ocupado = true);
    try {
      await PdcService.eliminar(pdc.id);
      _refrescar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDC eliminado'),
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
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;
    final cuotaAsync = ref.watch(pdcCuotaProvider);
    final listaAsync = ref.watch(pdcListaProvider(_params));

    return Scaffold(
      backgroundColor: p.bgColor,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: p.accent,
        foregroundColor: p.isDark ? Colors.black : Colors.white,
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PdcNuevoScreen()),
          );
          if (mounted) _refrescar();
        },
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text(
          'Nuevo PDC con IA',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              PadreModuleTopBar(
                titulo: 'Mis PDC',
                subtitulo: 'Plan de Desarrollo Curricular con IA',
                actions: [
                  IconButton(
                    icon: Icon(Icons.refresh_rounded, color: accentText),
                    tooltip: 'Actualizar',
                    onPressed: _refrescar,
                  ),
                ],
              ),
              if (_ocupado)
                LinearProgressIndicator(minHeight: 2.5, color: p.accent),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: () async => _refrescar(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      // Cuota de IA
                      cuotaAsync.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (cuota) => _CuotaIACard(cuota: cuota),
                      ),

                      // Buscador
                      DocenteSearchField(
                        controller: _searchCtrl,
                        hintText: 'Buscar por materia, grado o contenido...',
                        onChanged: _onSearchChanged,
                        onClear: () {
                          _debounce?.cancel();
                          setState(() {
                            _query = '';
                            _page = 1;
                          });
                        },
                      ),
                      const SizedBox(height: 12),

                      // Filtros de estado y trimestre
                      SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            PadreFilterPill(
                              label: 'Todos',
                              selected: _estado == null,
                              onTap: () => setState(() {
                                _estado = null;
                                _page = 1;
                              }),
                            ),
                            const SizedBox(width: 8),
                            PadreFilterPill(
                              label: 'Borrador',
                              activeColor: const Color(0xFFD97706),
                              selected: _estado == PdcEstado.borrador,
                              onTap: () => setState(() {
                                _estado = PdcEstado.borrador;
                                _page = 1;
                              }),
                            ),
                            const SizedBox(width: 8),
                            PadreFilterPill(
                              label: 'Finalizado',
                              activeColor: const Color(0xFF16A34A),
                              selected: _estado == PdcEstado.finalizado,
                              onTap: () => setState(() {
                                _estado = PdcEstado.finalizado;
                                _page = 1;
                              }),
                            ),
                            const SizedBox(width: 12),
                            for (final t in const [1, 2, 3]) ...[
                              PadreFilterPill(
                                label: 'T$t',
                                selected: _trimestre == t,
                                onTap: () => setState(() {
                                  _trimestre = _trimestre == t ? null : t;
                                  _page = 1;
                                }),
                              ),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Listado de PDC
                      listaAsync.when(
                        loading: () => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Center(
                            child: CircularProgressIndicator(color: p.accent),
                          ),
                        ),
                        error: (e, _) => SelectorHijosStateCard(
                          icon: Icons.cloud_off_rounded,
                          mensaje: 'No se pudieron cargar tus PDC.\n$e',
                          onRetry: _refrescar,
                        ),
                        data: (resp) {
                          if (resp.items.isEmpty) {
                            return const SelectorHijosStateCard(
                              icon: Icons.auto_awesome_outlined,
                              mensaje:
                                  'Todavía no tienes PDC registrados.\nTocá "Nuevo PDC con IA" para crear el primero.',
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DocenteSectionHeader(
                                icon: Icons.menu_book_rounded,
                                titulo: 'Tus planes',
                                countLabel: '${resp.total}',
                                trailing: resp.totalPages > 1
                                    ? Text(
                                        'Pág. ${resp.page}/${resp.totalPages}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: p.subtitleColor,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              ...resp.items.map(
                                (pdc) => _PdcCard(
                                  pdc: pdc,
                                  onTap: () async {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PdcDetalleScreen(pdcId: pdc.id),
                                      ),
                                    );
                                    if (mounted) _refrescar();
                                  },
                                  onDescargarPdf: () => _descargar(pdc, 'pdf'),
                                  onDescargarDocx: () =>
                                      _descargar(pdc, 'docx'),
                                  onDuplicar: () => _duplicar(pdc),
                                  onEliminar: () => _confirmarEliminar(pdc),
                                ),
                              ),
                              if (resp.totalPages > 1) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: _page > 1
                                          ? () => setState(() => _page--)
                                          : null,
                                      icon: const Icon(
                                        Icons.chevron_left_rounded,
                                        size: 20,
                                      ),
                                      label: const Text('Anterior'),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      child: Text(
                                        '$_page / ${resp.totalPages}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: p.titleColor,
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _page < resp.totalPages
                                          ? () => setState(() => _page++)
                                          : null,
                                      icon: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                      ),
                                      label: const Text('Siguiente'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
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
}

class _CuotaIACard extends StatelessWidget {
  const _CuotaIACard({required this.cuota});
  final PdcCuota cuota;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final agotada = cuota.restantes <= 0;
    final ratio = cuota.limite <= 0
        ? 0.0
        : (cuota.usadas / cuota.limite).clamp(0.0, 1.0);
    final accent = agotada ? const Color(0xFFDC2626) : const Color(0xFFEC4899);

    return DocenteSurfaceCard(
      highlighted: true,
      accentOverride: accent,
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DocenteIconBox(
                icon: Icons.auto_awesome_rounded,
                color: accent,
                size: 36,
                iconSize: 18,
                borderRadius: 10,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cuota de generación IA',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: p.titleColor,
                      ),
                    ),
                    if (cuota.reiniciaEl.isNotEmpty)
                      Text(
                        'Reinicia el ${cuota.reiniciaEl}',
                        style: TextStyle(
                          fontSize: 11.2,
                          color: p.subtitleColor,
                        ),
                      ),
                  ],
                ),
              ),
              DocenteBadgePill(
                label: '${cuota.restantes} disp.',
                color: accent,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: p.isDark
                  ? Colors.white.withValues(alpha: 0.09)
                  : accent.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(accent),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${cuota.usadas} de ${cuota.limite} generaciones utilizadas',
            style: TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w600,
              color: p.subtitleColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PdcCard extends StatelessWidget {
  const _PdcCard({
    required this.pdc,
    required this.onTap,
    required this.onDescargarPdf,
    required this.onDescargarDocx,
    required this.onDuplicar,
    required this.onEliminar,
  });

  final PdcResumen pdc;
  final VoidCallback onTap;
  final VoidCallback onDescargarPdf;
  final VoidCallback onDescargarDocx;
  final VoidCallback onDuplicar;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final finalizado = pdc.estado == PdcEstado.finalizado;
    final statusColor =
        finalizado ? const Color(0xFF16A34A) : const Color(0xFFD97706);

    return DocenteSurfaceCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: DocenteBadgePill(label: 'PDC N.º ${pdc.numero}'),
              ),
              const SizedBox(width: 6),
              DocenteBadgePill(
                label: pdc.estado.etiqueta,
                color: statusColor,
                icon: finalizado
                    ? Icons.check_circle_rounded
                    : Icons.edit_note_rounded,
              ),
              const Spacer(),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: p.subtitleColor),
                onSelected: (v) {
                  switch (v) {
                    case 'pdf':
                      onDescargarPdf();
                      break;
                    case 'docx':
                      onDescargarDocx();
                      break;
                    case 'duplicar':
                      onDuplicar();
                      break;
                    case 'eliminar':
                      onEliminar();
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'pdf',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.picture_as_pdf_rounded,
                          color: Color(0xFFEF4444)),
                      title: Text('Exportar PDF'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'docx',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.description_rounded,
                          color: Color(0xFF0288D1)),
                      title: Text('Exportar Word (.docx)'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'duplicar',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.copy_rounded),
                      title: Text('Duplicar'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'eliminar',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline_rounded,
                          color: Color(0xFFDC2626)),
                      title: Text('Eliminar',
                          style: TextStyle(color: Color(0xFFDC2626))),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const DocenteIconBox(
                icon: Icons.menu_book_rounded,
                color: Color(0xFFEC4899),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pdc.materiaNombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.titleColor,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pdc.gradoNombre} · ${pdc.nivelNombre}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        color: p.subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (pdc.contenidosInput.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              pdc.contenidosInput,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.2,
                height: 1.38,
                color: p.subtitleColor,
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
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                'T${pdc.trimestre} · ${pdc.semanas} sem.',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: p.isDark ? p.accent : p.accentDark,
                ),
              ),
              Text(
                '${pdc.fechaInicio} al ${pdc.fechaFin}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: p.subtitleColor,
                ),
              ),
              Text(
                'v${pdc.version}',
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
    );
  }
}
