import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../core/theme/app_colors.dart';
import '../models/notificacion_bandeja.dart';
import '../providers/alertas_badge_provider.dart';
import '../providers/notificacion_provider.dart';
import '../screens/dashboard/padre/alertas_screen.dart';
import '../screens/dashboard/padre/aviso_detalle_screen.dart';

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
const _maxPreview = 5;

String _tiempoCorto(DateTime fecha) {
  final d = DateTime.now().difference(fecha);
  if (d.inMinutes < 1) return 'Ahora';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return '${fecha.day} ${_meses[fecha.month - 1]}';
}

/// Campanita con badge que, al tocarla, despliega un panel corto con las
/// últimas notificaciones (máx. 8) — mismo patrón que NotificacionCampana.tsx
/// en la web: preview rápido acá, "Ver todos los avisos" abajo te manda a
/// la lista completa (AlertasScreen). Tocar una fila individual marca leído
/// y navega directo al detalle.
class NotificacionCampana extends ConsumerStatefulWidget {
  const NotificacionCampana({super.key});

  @override
  ConsumerState<NotificacionCampana> createState() =>
      _NotificacionCampanaState();
}

class _NotificacionCampanaState extends ConsumerState<NotificacionCampana> {
  final _link = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _abierto = false;

  @override
  void dispose() {
    _cerrar(actualizarEstado: false);
    super.dispose();
  }

  void _alternar() {
    if (_abierto) {
      _cerrar();
    } else {
      ref.read(bandejaProvider.notifier).refrescar();
      _abrir();
    }
  }

  void _abrir() {
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => Stack(
        children: [
          // Barrera invisible: tocar afuera del panel lo cierra.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _cerrar,
            ),
          ),
          CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.bottomRight,
            followerAnchor: Alignment.topRight,
            offset: const Offset(0, 10),
            child: _PanelNotificaciones(onCerrar: _cerrar),
          ),
        ],
      ),
    );
    overlay.insert(_overlayEntry!);
    setState(() => _abierto = true);
  }

  void _cerrar({bool actualizarEstado = true}) {
    final entry = _overlayEntry;
    _overlayEntry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
    _abierto = false;
    if (actualizarEstado && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = ref.watch(alertasBadgeProvider);

    return CompositedTransformTarget(
      link: _link,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _alternar,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Icon(
                  badge.total > 0
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_outlined,
                  size: 19,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
          if (badge.total > 0)
            Positioned(
              top: -2,
              right: -2,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.5,
                    vertical: 1.5,
                  ),
                  constraints: const BoxConstraints(minWidth: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: theme.scaffoldBackgroundColor,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    badge.total > 9 ? '9+' : '${badge.total}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onError,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PanelNotificaciones extends ConsumerWidget {
  const _PanelNotificaciones({required this.onCerrar});
  final VoidCallback onCerrar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final bandeja = ref.watch(bandejaProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final anchoPanel = screenWidth < 340 ? screenWidth - 48 : 288.0;

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(18),
      color: theme.colorScheme.surface,
      shadowColor: Colors.black.withValues(alpha: 0.25),
      child: Container(
        width: anchoPanel,
        constraints: const BoxConstraints(maxHeight: 360),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: marca.withValues(alpha: isDark ? 0.15 : 0.2),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: marca.withValues(alpha: isDark ? 0.1 : 0.06),
              ),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: marca,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Icon(
                      Icons.notifications_active_rounded,
                      size: 12,
                      color: isDark ? Colors.black : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'Avisos',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  if (bandeja.noLeidas > 0)
                    GestureDetector(
                      onTap: () => ref
                          .read(bandejaProvider.notifier)
                          .marcarTodasLeidas(),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.done_all_rounded,
                          size: 16,
                          color: marca,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Lista corta
            Flexible(
              child: bandeja.isLoading && bandeja.notificaciones.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      ),
                    )
                  : bandeja.notificaciones.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Column(
                        children: [
                          const Text('🔔', style: TextStyle(fontSize: 24)),
                          const SizedBox(height: 5),
                          Text(
                            'Sin avisos por ahora',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: bandeja.notificaciones.length > _maxPreview
                          ? _maxPreview
                          : bandeja.notificaciones.length,
                      separatorBuilder: (_, _) => Divider(
                        height: 1,
                        color: theme.dividerColor.withValues(alpha: 0.3),
                      ),
                      itemBuilder: (context, i) => _FilaPreview(
                        notif: bandeja.notificaciones[i],
                        marca: marca,
                        onTap: () {
                          final notif = bandeja.notificaciones[i];
                          onCerrar();
                          if (!notif.leido) {
                            ref
                                .read(bandejaProvider.notifier)
                                .marcarLeido(notif.notificacionId);
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AvisoDetalleScreen(
                                notificacionId: notif.notificacionId,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
            // Footer
            Material(
              color: marca.withValues(alpha: isDark ? 0.06 : 0.04),
              child: InkWell(
                onTap: () {
                  onCerrar();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AlertasScreen()),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Ver todos los avisos',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: marca,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(Icons.open_in_new_rounded, size: 12, color: marca),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilaPreview extends StatelessWidget {
  const _FilaPreview({
    required this.notif,
    required this.marca,
    required this.onTap,
  });
  final NotificacionBandeja notif;
  final Color marca;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: !notif.leido
              ? marca.withValues(alpha: isDark ? 0.07 : 0.05)
              : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: notif.leido ? Colors.transparent : marca,
              width: 3,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: notif.leido
                                ? FontWeight.w500
                                : FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _tiempoCorto(notif.recibidoEn),
                        style: TextStyle(
                          fontSize: 10,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notif.mensaje,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
