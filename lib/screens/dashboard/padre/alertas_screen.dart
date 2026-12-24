import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/notificacion_bandeja.dart';
import '../../../providers/notificacion_provider.dart';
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

/// Avisos institucionales del padre (notificacion_institucional / bandeja).
/// NOTA: el riesgo académico (ML) queda afuera a propósito — está en
/// reconstrucción. Los archivos ya existen (alerta_rendimiento_*) listos
/// para reconectarlos acá cuando esté estable: bastaría con volver a
/// meter el TabBar de dos pestañas que tenía antes.
class AlertasScreen extends ConsumerWidget {
  const AlertasScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bandeja = ref.watch(bandejaProvider);
    final notifier = ref.read(bandejaProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: RefreshIndicator(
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: notifier.marcarTodasLeidas,
                      icon: const Icon(Icons.done_all_rounded, size: 16),
                      label: Text('Marcar ${bandeja.noLeidas} como leídas'),
                    ),
                  ),
                ),
              Expanded(
                child: bandeja.isLoading && bandeja.notificaciones.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : bandeja.notificaciones.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text('🔔', style: TextStyle(fontSize: 40)),
                          ),
                          SizedBox(height: 8),
                          Center(child: Text('Sin avisos por ahora')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: bandeja.notificaciones.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, i) => _AvisoTile(
                          notif: bandeja.notificaciones[i],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AvisoDetalleScreen(
                                notificacionId:
                                    bandeja.notificaciones[i].notificacionId,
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
    );
  }
}

class _AvisoTile extends StatelessWidget {
  const _AvisoTile({required this.notif, required this.onTap});
  final NotificacionBandeja notif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final marca = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;

    return Material(
      color: notif.leido
          ? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3)
          : marca.withValues(alpha: isDark ? 0.1 : 0.06),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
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
                            style: TextStyle(
                              fontWeight: notif.leido
                                  ? FontWeight.w500
                                  : FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        Text(
                          _tiempoCorto(notif.recibidoEn),
                          style: TextStyle(
                            fontSize: 10.5,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notif.mensaje,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.65,
                        ),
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
