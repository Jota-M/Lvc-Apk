import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/hijo.dart';
import '../../../models/libreta_escolar.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/padre_notas_provider.dart';
import '../../../services/padre_notas_service.dart';
import '../../../utils/pdf_share_helper.dart';
import '../../../widgets/boletin_detalle_padre_view.dart';
import '../../../widgets/selector_hijos_layout.dart';
import '../../../widgets/vista_libreta_escolar.dart';

/// Notas y Boletín del padre — alineado 1:1 con
/// `app/dashboard/padre/calificaciones/page.tsx` de la web:
/// - Vista principal: Libreta Escolar Electrónica (Inicial, Primaria, Secundaria)
///   + descarga oficial en PDF (guardar o compartir).
/// - Modo "Ver en detalle": selector de trimestre + cards por dimensión
///   con evaluaciones individuales desplegables (`Todas` / `Por dimensión`),
///   o informe e indicadores cualitativos en Educación Inicial.
class NotasScreen extends ConsumerStatefulWidget {
  const NotasScreen({super.key, required this.hijo});

  final Hijo hijo;

  @override
  ConsumerState<NotasScreen> createState() => _NotasScreenState();
}

class _NotasScreenState extends ConsumerState<NotasScreen> {
  late Hijo _hijoActivo;
  bool _vistaDetalle = false;
  bool _descargandoPdf = false;

  @override
  void initState() {
    super.initState();
    _hijoActivo = widget.hijo;
  }

  String _normalizarSlug(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  Future<void> _descargarPdf() async {
    final matriculaId = _hijoActivo.matriculaId;
    if (matriculaId == null || _descargandoPdf) return;

    setState(() => _descargandoPdf = true);
    try {
      final bytes = await PadreNotasService.descargarLibretaPdf(matriculaId);
      final nivelRaw = (_hijoActivo.nivel ?? '').toLowerCase();
      final nivelSlug = nivelRaw.contains('inicial')
          ? 'inicial'
          : (nivelRaw.contains('primaria') ? 'primaria' : 'secundaria');
      final apellidoSlug = _normalizarSlug(_hijoActivo.apellidos);
      final nombreArchivo =
          'libreta_${nivelSlug}_${apellidoSlug.isNotEmpty ? apellidoSlug : matriculaId}';

      if (!mounted) return;
      await mostrarOpcionesDescarga(
        context: context,
        bytes: bytes,
        nombreArchivo: nombreArchivo,
        extension: 'pdf',
        mimeType: 'application/pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo descargar la Libreta Escolar: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _descargandoPdf = false);
    }
  }

  Future<void> _refrescar() async {
    final matriculaId = _hijoActivo.matriculaId;
    if (matriculaId == null) return;

    if (!_vistaDetalle) {
      ref.invalidate(libretaHijoProvider(matriculaId));
      await ref
          .read(libretaHijoProvider(matriculaId).future)
          .catchError((_) => const LibretaEscolarData(
                nivelTipo: 'secundaria',
                gestion: '',
                turno: '',
                codigoRude: '',
                nombreCompleto: '',
                anioEscolaridad: '',
              ));
      return;
    }

    final periodoId =
        ref.read(periodoSeleccionadoHijoProvider(_hijoActivo.estudianteId));
    if (periodoId != null) {
      ref.invalidate(boletinHijoProvider((matriculaId, periodoId)));
      ref.invalidate(boletinDetalleHijoProvider((matriculaId, periodoId)));
      ref.invalidate(
        calificacionesDetalleHijoProvider((matriculaId, periodoId)),
      );
      ref.invalidate(inicialDetalleHijoProvider((matriculaId, periodoId)));
    }
    if (_hijoActivo.periodoAcademicoId != null) {
      ref.invalidate(
        periodosEvaluacionHijoProvider(_hijoActivo.periodoAcademicoId!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final primaryEnd =
        isDark ? AppColors.darkPrimaryVariant : AppColors.lightPrimaryVariant;
    final onPrimary = isDark ? const Color(0xFF07162A) : Colors.white;

    final hijosAsync = ref.watch(hijosProvider);
    final hijos = hijosAsync.valueOrNull ?? const <Hijo>[];
    final matriculaId = _hijoActivo.matriculaId;
    final periodoAcademicoId = _hijoActivo.periodoAcademicoId;

    final libretaAsync =
        matriculaId != null ? ref.watch(libretaHijoProvider(matriculaId)) : null;
    final esInicial =
        (_hijoActivo.nivel?.toLowerCase().contains('inicial') ?? false) ||
            (libretaAsync?.valueOrNull?.esInicial ?? false);

    final gradoInfo = [
      if (_hijoActivo.grado != null && _hijoActivo.grado!.trim().isNotEmpty)
        _hijoActivo.grado!.trim(),
      if (_hijoActivo.paralelo != null &&
          _hijoActivo.paralelo!.trim().isNotEmpty)
        '"${_hijoActivo.paralelo!.trim()}"',
    ].join(' ');

    final promedioHeader = libretaAsync?.valueOrNull?.resumen.promedioActual;

    final p = SelectorHijosPalette.of(context);
    final accentIcon = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PadreModuleTopBar(
                titulo: 'Notas y Boletín',
                subtitulo: _vistaDetalle ? 'Vista detallada' : 'Libreta Escolar',
                actions: [
                  IconButton(
                    tooltip: 'Actualizar',
                    icon: Icon(Icons.refresh_rounded, color: accentIcon),
                    onPressed: matriculaId == null ? null : _refrescar,
                  ),
                  IconButton(
                    tooltip: 'Descargar Libreta PDF',
                    onPressed: matriculaId == null || _descargandoPdf
                        ? null
                        : _descargarPdf,
                    icon: _descargandoPdf
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primary,
                            ),
                          )
                        : Icon(
                            Icons.picture_as_pdf_rounded,
                            color: accentIcon,
                          ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
          // ── Cabecera compacta del estudiante + chips + selector de vista ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _hijoActivo.nombreCompleto.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (gradoInfo.isNotEmpty)
                            Text(
                              _vistaDetalle
                                  ? '$gradoInfo · Vista Detallada'
                                  : gradoInfo,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (esInicial)
                      _HeaderBadge(
                        icon: Icons.child_care_rounded,
                        label: 'Cualitativa',
                        color: primary,
                        isDark: isDark,
                      )
                    else if (promedioHeader != null)
                      _HeaderBadge(
                        icon: Icons.bar_chart_rounded,
                        label: 'Prom. ${formatNota(promedioHeader)}',
                        color: primary,
                        isDark: isDark,
                      ),
                  ],
                ),

                // Selector inline de hijo (solo si tiene más de uno)
                if (hijos.length > 1) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: hijos.map((h) {
                        final activo =
                            h.estudianteId == _hijoActivo.estudianteId;
                        final iniciales =
                            '${h.nombres.isNotEmpty ? h.nombres[0] : ''}${h.apellidos.isNotEmpty ? h.apellidos[0] : ''}'
                                .toUpperCase();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(() => _hijoActivo = h),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: activo
                                    ? primary.withValues(
                                        alpha: isDark ? 0.18 : 0.10,
                                      )
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.04),
                                border: Border.all(
                                  color: activo
                                      ? primary
                                      : theme.colorScheme.onSurface
                                          .withValues(alpha: 0.12),
                                  width: activo ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: activo
                                        ? primary
                                        : primary.withValues(alpha: 0.2),
                                    child: Text(
                                      iniciales,
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        color: activo ? onPrimary : primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        h.nombreCorto,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: activo ? primary : null,
                                          height: 1.15,
                                        ),
                                      ),
                                      if (h.grado != null &&
                                          h.grado!.trim().isNotEmpty)
                                        Text(
                                          h.grado!.trim(),
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.55),
                                            height: 1.1,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],

                const SizedBox(height: 10),

                // Toggle segmentado: Libreta Escolar vs Ver en detalle
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.black.withValues(alpha: 0.05),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeTab(
                          icon: Icons.auto_stories_rounded,
                          label: 'Libreta Escolar',
                          activo: !_vistaDetalle,
                          primary: primary,
                          primaryEnd: primaryEnd,
                          onPrimary: onPrimary,
                          onTap: () => setState(() => _vistaDetalle = false),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _ModeTab(
                          icon: Icons.insights_rounded,
                          label: 'Ver en detalle',
                          activo: _vistaDetalle,
                          primary: primary,
                          primaryEnd: primaryEnd,
                          onPrimary: onPrimary,
                          onTap: () => setState(() => _vistaDetalle = true),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // ── Cuerpo ──
          Expanded(
            child: matriculaId == null || periodoAcademicoId == null
                ? const SelectorHijosStateCard(
                    icon: Icons.school_outlined,
                    mensaje:
                        'Tu hijo no tiene una matrícula activa en el período actual.',
                  )
                : !_vistaDetalle
                    ? _LibretaTab(
                        matriculaId: matriculaId,
                        descargandoPdf: _descargandoPdf,
                        onVerDetalle: () =>
                            setState(() => _vistaDetalle = true),
                        onDescargarPdf: _descargarPdf,
                        onRefresh: _refrescar,
                      )
                    : _DetalleTab(
                        estudianteId: _hijoActivo.estudianteId,
                        matriculaId: matriculaId,
                        periodoAcademicoId: periodoAcademicoId,
                        esInicial: esInicial,
                        onRefresh: _refrescar,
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

class _LibretaTab extends ConsumerWidget {
  const _LibretaTab({
    required this.matriculaId,
    required this.descargandoPdf,
    required this.onVerDetalle,
    required this.onDescargarPdf,
    required this.onRefresh,
  });

  final int matriculaId;
  final bool descargandoPdf;
  final VoidCallback onVerDetalle;
  final VoidCallback onDescargarPdf;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final libretaAsync = ref.watch(libretaHijoProvider(matriculaId));

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: libretaAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 60),
            const Icon(Icons.error_outline_rounded, size: 46, color: Colors.grey),
            const SizedBox(height: 12),
            const Text(
              'No se pudo cargar la Libreta Escolar',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              '$e',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton.icon(
                onPressed: () => ref.invalidate(libretaHijoProvider(matriculaId)),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ),
          ],
        ),
        data: (libreta) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            VistaLibretaEscolar(
              libreta: libreta,
              descargandoPdf: descargandoPdf,
              onVerDetalle: onVerDetalle,
              onDescargarPdf: onDescargarPdf,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetalleTab extends ConsumerWidget {
  const _DetalleTab({
    required this.estudianteId,
    required this.matriculaId,
    required this.periodoAcademicoId,
    required this.esInicial,
    required this.onRefresh,
  });

  final int estudianteId;
  final int matriculaId;
  final int periodoAcademicoId;
  final bool esInicial;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final periodosAsync =
        ref.watch(periodosEvaluacionHijoProvider(periodoAcademicoId));
    final periodoSeleccionado =
        ref.watch(periodoSeleccionadoHijoProvider(estudianteId));

    return periodosAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No se pudieron cargar los trimestres: $e',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (periodos) {
        if (periodos.isEmpty) {
          return const Center(
            child: Text('Todavía no hay trimestres configurados.'),
          );
        }

        final ordenados = [...periodos]
          ..sort((a, b) => a.orden.compareTo(b.orden));
        final activoId =
            ordenados.any((p) => p.id == periodoSeleccionado)
                ? periodoSeleccionado!
                : ordenados.first.id;

        if (periodoSeleccionado != activoId) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ref
                .read(periodoSeleccionadoHijoProvider(estudianteId).notifier)
                .state = activoId;
          });
        }

        final periodoNombre =
            ordenados.firstWhere((p) => p.id == activoId).nombre;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ordenados.map((p) {
                    final activo = p.id == activoId;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(p.nombre),
                        selected: activo,
                        selectedColor:
                            primary.withValues(alpha: isDark ? 0.28 : 0.15),
                        side: BorderSide(
                          color: activo
                              ? primary
                              : Theme.of(context).dividerColor,
                        ),
                        labelStyle: TextStyle(
                          color: activo ? primary : null,
                          fontWeight:
                              activo ? FontWeight.w800 : FontWeight.w500,
                        ),
                        onSelected: (_) => ref
                            .read(
                              periodoSeleccionadoHijoProvider(estudianteId)
                                  .notifier,
                            )
                            .state = p.id,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: esInicial
                    ? BoletinCualitativoInicialView(
                        matriculaId: matriculaId,
                        periodoId: activoId,
                        periodoNombre: periodoNombre,
                      )
                    : _BoletinCuantitativoDetalle(
                        matriculaId: matriculaId,
                        periodoEvaluacionId: activoId,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BoletinCuantitativoDetalle extends ConsumerWidget {
  const _BoletinCuantitativoDetalle({
    required this.matriculaId,
    required this.periodoEvaluacionId,
  });

  final int matriculaId;
  final int periodoEvaluacionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boletinAsync = ref.watch(
      boletinDetalleHijoProvider((matriculaId, periodoEvaluacionId)),
    );

    return boletinAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Error al cargar las notas: $e',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (boletin) => BoletinDetallePadreView(
        boletin: boletin,
        matriculaId: matriculaId,
        periodoEvaluacionId: periodoEvaluacionId,
      ),
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.icon,
    required this.label,
    required this.activo,
    required this.primary,
    required this.primaryEnd,
    required this.onPrimary,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool activo;
  final Color primary;
  final Color primaryEnd;
  final Color onPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.65);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient:
            activo ? LinearGradient(colors: [primary, primaryEnd]) : null,
        boxShadow: activo
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: activo ? onPrimary : muted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: activo ? onPrimary : muted,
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
