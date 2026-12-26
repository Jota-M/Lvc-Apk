import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/transporte_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'cuotas_transporte_screen.dart';

class TransporteScreen extends ConsumerWidget {
  const TransporteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final hijosAsync = ref.watch(hijosTransporteProvider);

    return SelectorHijosLayout(
      tituloHeader: 'Transporte',
      subtitulo: 'Elige a tu hijo para consultar su transporte escolar.',
      emblemTopIcon: Icons.directions_bus_filled_rounded,
      emblemBaseIcon: Icons.route_rounded,
      headerBadgeIcon: Icons.directions_bus_rounded,
      child: hijosAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
        error: (_, _) => SelectorHijosStateCard(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No pudimos cargar a tus hijos con transporte.',
          onRetry: () => ref.invalidate(hijosTransporteProvider),
        ),
        data: (hijos) {
          if (hijos.isEmpty) {
            return const SelectorHijosStateCard(
              icon: Icons.directions_bus_outlined,
              mensaje: 'Ninguno de tus hijos tiene transporte contratado.',
            );
          }

          return SelectorHijosListBody(
            seccionTitulo: 'Mis hijos',
            contadorLabel: '${hijos.length} hijo${hijos.length == 1 ? '' : 's'}',
            onRefresh: () async => ref.invalidate(hijosTransporteProvider),
            cards: [
              for (final hijo in hijos)
                HijoSelectorItemCard(
                  nombre: hijo.nombreCompleto,
                  fotoUrl: hijo.fotoUrl,
                  avatarFallbackIcon: Icons.directions_bus_filled_rounded,
                  subtituloPill: [hijo.rutaNombre, hijo.paradaNombre]
                      .where((e) => e != null && e.trim().isNotEmpty)
                      .join(' · '),
                  extraBadges: [
                    HijoEstadoBadge(
                      label: '${hijo.cuotasPagadas} al día',
                      color: const Color(0xFF16A34A),
                    ),
                    if (hijo.cuotasPendientes > 0)
                      HijoEstadoBadge(
                        label:
                            '${hijo.cuotasPendientes} pendiente${hijo.cuotasPendientes == 1 ? '' : 's'}',
                        color: const Color(0xFFEF4444),
                      ),
                  ],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CuotasTransporteScreen(hijo: hijo),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
