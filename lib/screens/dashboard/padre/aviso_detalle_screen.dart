import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../models/notificacion_bandeja.dart';
import '../../../providers/notificacion_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';

const _meses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

String _fechaLarga(DateTime f) {
  final hora = TimeOfDay.fromDateTime(f);
  final h = hora.hourOfPeriod == 0 ? 12 : hora.hourOfPeriod;
  final m = hora.minute.toString().padLeft(2, '0');
  final periodo = hora.period == DayPeriod.am ? 'AM' : 'PM';
  return '${f.day} de ${_meses[f.month - 1]} de ${f.year} · $h:$m $periodo';
}

String _etiquetaTipo(TipoNotificacion t) {
  switch (t) {
    case TipoNotificacion.pagoVencido:
      return 'Pago vencido';
    case TipoNotificacion.comunicadoGrado:
      return 'Comunicado de grado';
    case TipoNotificacion.notificacionIndividual:
      return 'Notificación personal';
    case TipoNotificacion.avisoGeneral:
      return 'Aviso general';
  }
}

Color _colorPrioridad(PrioridadNotificacion p) {
  switch (p) {
    case PrioridadNotificacion.urgente:
      return const Color(0xFFEF4444);
    case PrioridadNotificacion.alta:
      return const Color(0xFFF59E0B);
    case PrioridadNotificacion.normal:
      return const Color(0xFF0288D1);
    case PrioridadNotificacion.baja:
      return const Color(0xFF6B7280);
  }
}

/// Detalle de un aviso institucional con la paleta unificada del módulo de padres.
class AvisoDetalleScreen extends ConsumerStatefulWidget {
  const AvisoDetalleScreen({super.key, required this.notificacionId});
  final int notificacionId;

  @override
  ConsumerState<AvisoDetalleScreen> createState() => _AvisoDetalleScreenState();
}

class _AvisoDetalleScreenState extends ConsumerState<AvisoDetalleScreen> {
  bool _yaIntentoMarcar = false;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final detalleAsync = ref.watch(
      notificacionDetalleProvider(widget.notificacionId),
    );
    final accentText = p.isDark ? p.accent : p.accentDark;

    detalleAsync.whenData((detalle) {
      if (!detalle.leido && !_yaIntentoMarcar) {
        _yaIntentoMarcar = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref
              .read(bandejaProvider.notifier)
              .marcarLeido(detalle.notificacionId);
        });
      }
    });

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Aviso',
                subtitulo: 'Comunicado institucional',
                trailingIcon: Icons.campaign_rounded,
              ),
              Expanded(
                child: detalleAsync.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(color: p.accent),
                  ),
                  error: (e, _) => SelectorHijosStateCard(
                    icon: Icons.error_outline_rounded,
                    mensaje: 'No se pudo cargar el aviso.',
                    onRetry: () => ref.invalidate(
                      notificacionDetalleProvider(widget.notificacionId),
                    ),
                  ),
                  data: (detalle) => ListView(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                    children: [
                      if (detalle.fotoUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Image.network(
                              detalle.fotoUrl!,
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                if (progress == null) return child;
                                return Container(
                                  color: p.cardBg,
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: p.accent,
                                    ),
                                  ),
                                );
                              },
                              errorBuilder: (_, _, _) => Container(
                                color: p.cardBg,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: p.subtitleColor.withValues(alpha: 0.4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: p.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: p.isDark
                                ? Colors.white.withValues(alpha: 0.14)
                                : p.accent.withValues(alpha: 0.14),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: p.isDark
                                  ? Colors.black.withValues(alpha: 0.34)
                                  : const Color(0xFF0288D1)
                                      .withValues(alpha: 0.06),
                              blurRadius: 14,
                              offset: const Offset(0, 5),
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
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.accent.withValues(
                                      alpha: p.isDark ? 0.20 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    _etiquetaTipo(detalle.tipo),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: accentText,
                                    ),
                                  ),
                                ),
                                if (detalle.prioridad ==
                                        PrioridadNotificacion.urgente ||
                                    detalle.prioridad ==
                                        PrioridadNotificacion.alta)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: _colorPrioridad(
                                            detalle.prioridad,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        detalle.prioridad ==
                                                PrioridadNotificacion.urgente
                                            ? 'Urgente'
                                            : 'Prioridad alta',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: _colorPrioridad(
                                            detalle.prioridad,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              detalle.titulo,
                              style: TextStyle(
                                fontSize: 19.5,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                                color: p.titleColor,
                              ),
                            ),
                            if (detalle.enviadaEn != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _fechaLarga(detalle.enviadaEn!),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: p.subtitleColor,
                                ),
                              ),
                            ],
                            Divider(
                              height: 26,
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.10)
                                  : const Color(0xFFE3ECF5),
                            ),
                            Text(
                              detalle.mensaje,
                              style: TextStyle(
                                fontSize: 14.5,
                                height: 1.55,
                                color: p.titleColor,
                              ),
                            ),
                            if (detalle.adjuntoUrl != null) ...[
                              const SizedBox(height: 20),
                              _AdjuntoCard(
                                url: detalle.adjuntoUrl!,
                                nombre: detalle.adjuntoNombre,
                              ),
                            ],
                          ],
                        ),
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

class _AdjuntoCard extends StatelessWidget {
  const _AdjuntoCard({required this.url, required this.nombre});
  final String url;
  final String? nombre;

  Future<void> _abrir(BuildContext context) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el adjunto')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Material(
      color: p.accent.withValues(alpha: p.isDark ? 0.12 : 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.accent.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _abrir(context),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: p.isDark ? 0.20 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.attach_file_rounded,
                  color: accentText,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre ?? 'Ver adjunto',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: p.titleColor,
                      ),
                    ),
                    Text(
                      'Toca para abrir',
                      style: TextStyle(fontSize: 11.5, color: p.subtitleColor),
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new_rounded, size: 16, color: accentText),
            ],
          ),
        ),
      ),
    );
  }
}
