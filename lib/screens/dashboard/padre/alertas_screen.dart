import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/notificacion_bandeja.dart';
import '../../../providers/notificacion_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'aviso_detalle_screen.dart';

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

String _tiempoCorto(DateTime fecha) {
  final d = DateTime.now().difference(fecha);
  if (d.inMinutes < 1) return 'Ahora';
  if (d.inMinutes < 60) return '${d.inMinutes}m';
  if (d.inHours < 24) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return '${fecha.day} ${_meses[fecha.month - 1]}';
}

/// Avisos institucionales del padre con el estilo visual unificado
/// (fondo sutil con olas, barra superior minimalista y cards limpias).
class AlertasScreen extends ConsumerStatefulWidget {
  const AlertasScreen({super.key});

  @override
  ConsumerState<AlertasScreen> createState() => _AlertasScreenState();
}

class _AlertasScreenState extends ConsumerState<AlertasScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bandeja = ref.read(bandejaProvider);
      if (!bandeja.isLoading) {
        ref.read(bandejaProvider.notifier).refrescar();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final bandeja = ref.watch(bandejaProvider);
    final notifier = ref.read(bandejaProvider.notifier);
    final accentText = p.isDark ? p.accent : p.accentDark;

    return Scaffold(
      backgroundColor: p.bgColor,
      body: SubtleWavesBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const PadreModuleTopBar(
                titulo: 'Avisos',
                subtitulo: 'Comunicados del colegio',
                trailingIcon: Icons.notifications_active_rounded,
              ),
              Expanded(
                child: RefreshIndicator(
                  color: p.accent,
                  onRefresh: notifier.refrescar,
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (n) {
                      if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
                        notifier.cargarMas();
                      }
                      return false;
                    },
                    child: Column(
                      children: [
                        if (bandeja.noLeidas > 0)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.accent.withValues(
                                        alpha: p.isDark ? 0.20 : 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${bandeja.noLeidas} sin leer',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: accentText,
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Material(
                                    color: p.cardBg,
                                    shape: StadiumBorder(
                                      side: BorderSide(
                                        color: p.accent.withValues(alpha: 0.30),
                                      ),
                                    ),
                                    child: InkWell(
                                      customBorder: const StadiumBorder(),
                                      onTap: notifier.marcarTodasLeidas,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.done_all_rounded,
                                              size: 15,
                                              color: accentText,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                'Marcar leídas',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: accentText,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: bandeja.isLoading &&
                                  bandeja.notificaciones.isEmpty
                              ? Center(
                                  child: CircularProgressIndicator(
                                    color: p.accent,
                                  ),
                                )
                              : bandeja.error != null &&
                                      bandeja.notificaciones.isEmpty
                                  ? LayoutBuilder(
                                      builder: (context, constraints) =>
                                          SingleChildScrollView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child: SelectorHijosStateCard(
                                            icon: Icons.cloud_off_rounded,
                                            mensaje: bandeja.error!,
                                            onRetry: notifier.refrescar,
                                          ),
                                        ),
                                      ),
                                    )
                                  : bandeja.notificaciones.isEmpty
                                  ? LayoutBuilder(
                                      builder: (context, constraints) =>
                                          SingleChildScrollView(
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            minHeight: constraints.maxHeight,
                                          ),
                                          child: const SelectorHijosStateCard(
                                            icon: Icons
                                                .notifications_none_rounded,
                                            mensaje:
                                                'No tienes avisos pendientes por ahora.',
                                          ),
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        10,
                                        16,
                                        28,
                                      ),
                                      itemCount: bandeja.notificaciones.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (context, i) => _AvisoTile(
                                        notif: bandeja.notificaciones[i],
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => AvisoDetalleScreen(
                                              notificacionId: bandeja
                                                  .notificaciones[i]
                                                  .notificacionId,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                        ),
                      ],
                    ),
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

class _AvisoTile extends StatelessWidget {
  const _AvisoTile({required this.notif, required this.onTap});
  final NotificacionBandeja notif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    final noLeido = !notif.leido;
    final iconColor = noLeido
        ? (p.isDark ? p.accent : p.accentDark)
        : p.subtitleColor.withValues(alpha: 0.7);
    final bgColor = noLeido
        ? Color.alphaBlend(
            p.accent.withValues(alpha: p.isDark ? 0.10 : 0.045),
            p.cardBg,
          )
        : p.cardBg;
    final borderColor = noLeido
        ? p.accent.withValues(alpha: p.isDark ? 0.38 : 0.30)
        : (p.isDark
            ? Colors.white.withValues(alpha: 0.12)
            : p.accent.withValues(alpha: 0.12));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: 0.32)
                : const Color(0xFF0288D1).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: borderColor, width: noLeido ? 1.3 : 1.0),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: noLeido
                            ? p.accent.withValues(alpha: p.isDark ? 0.22 : 0.12)
                            : (p.isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : const Color(0xFFEBF3FA)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        noLeido
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                        size: 20,
                        color: iconColor,
                      ),
                    ),
                    if (noLeido)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: p.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: bgColor, width: 1.8),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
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
                                fontWeight:
                                    noLeido ? FontWeight.w800 : FontWeight.w600,
                                fontSize: 13.8,
                                color: p.titleColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.isDark
                                  ? Colors.white.withValues(alpha: 0.07)
                                  : const Color(0xFFF0F5FA),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _tiempoCorto(notif.recibidoEn),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: p.subtitleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        notif.mensaje,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.38,
                          color: p.subtitleColor,
                        ),
                      ),
                    ],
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
