import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/notificacion_bandeja.dart';
import '../../../providers/notificacion_provider.dart';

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

/// Detalle de un aviso — GET /notificaciones/mis-notificaciones/:id.
/// Al entrar, si todavía no está leído, se marca automáticamente (mismo
/// comportamiento que al hacer click en la campanita de la web).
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
    final detalleAsync = ref.watch(
      notificacionDetalleProvider(widget.notificacionId),
    );
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    // Efecto secundario controlado: si el detalle ya cargó y viene sin
    // leer, lo marcamos leído una sola vez (la bandeja de atrás se
    // actualiza optimistamente a través del mismo notifier).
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
      appBar: AppBar(title: const Text('Aviso')),
      body: detalleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudo cargar el aviso: $e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (detalle) => ListView(
          padding: const EdgeInsets.all(0),
          children: [
            if (detalle.fotoUrl != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  detalle.fotoUrl!,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (_, _, _) => Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: marca.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _etiquetaTipo(detalle.tipo),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: marca,
                          ),
                        ),
                      ),
                      if (detalle.prioridad == PrioridadNotificacion.urgente ||
                          detalle.prioridad == PrioridadNotificacion.alta) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _colorPrioridad(detalle.prioridad),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          detalle.prioridad == PrioridadNotificacion.urgente
                              ? 'Urgente'
                              : 'Prioridad alta',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: _colorPrioridad(detalle.prioridad),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    detalle.titulo,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (detalle.enviadaEn != null)
                    Text(
                      _fechaLarga(detalle.enviadaEn!),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    detalle.mensaje,
                    style: const TextStyle(fontSize: 15, height: 1.5),
                  ),
                  if (detalle.adjuntoUrl != null) ...[
                    const SizedBox(height: 24),
                    _AdjuntoCard(
                      url: detalle.adjuntoUrl!,
                      nombre: detalle.adjuntoNombre,
                      marca: marca,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdjuntoCard extends StatelessWidget {
  const _AdjuntoCard({
    required this.url,
    required this.nombre,
    required this.marca,
  });
  final String url;
  final String? nombre;
  final Color marca;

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
    final theme = Theme.of(context);
    return Material(
      color: marca.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _abrir(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: marca.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: marca.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.attach_file_rounded, color: marca, size: 20),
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
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'Toca para abrir',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.open_in_new_rounded, size: 16, color: marca),
            ],
          ),
        ),
      ),
    );
  }
}
