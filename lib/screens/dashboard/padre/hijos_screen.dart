import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/hijos_provider.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'mensualidades_screen.dart';
import 'pago_familiar_screen.dart';

class HijosScreen extends ConsumerWidget {
  const HijosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);
    final hijosAsync = ref.watch(hijosProvider);

    return SelectorHijosLayout(
      tituloHeader: 'Mensualidades',
      subtitulo: 'Elige a tu hijo para consultar sus mensualidades.',
      emblemTopIcon: Icons.credit_card_rounded,
      emblemBaseIcon: Icons.account_balance_wallet_rounded,
      headerBadgeIcon: Icons.payments_rounded,
      child: hijosAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
        error: (_, _) => SelectorHijosStateCard(
          icon: Icons.cloud_off_rounded,
          mensaje: 'No pudimos cargar a tus hijos.',
          onRetry: () => ref.invalidate(hijosProvider),
        ),
        data: (hijos) {
          if (hijos.isEmpty) {
            return const SelectorHijosStateCard(
              icon: Icons.person_search_rounded,
              mensaje: 'No encontramos hijos vinculados a tu cuenta todavía.',
            );
          }

          return SelectorHijosListBody(
            seccionTitulo: 'Mis hijos',
            contadorLabel: '${hijos.length} hijo${hijos.length == 1 ? '' : 's'}',
            onRefresh: () async => ref.invalidate(hijosProvider),
            topAction: hijos.length > 1
                ? OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PagoFamiliarScreen(hijos: hijos),
                      ),
                    ),
                    icon: Icon(Icons.people_alt_outlined, color: p.accent),
                    label: Text(
                      'Pagar mensualidades de varios hijos juntas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: p.isDark ? p.accent : p.accentDark,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      backgroundColor: p.cardBg,
                      side: BorderSide(
                        color: p.accent.withValues(alpha: p.isDark ? 0.35 : 0.28),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  )
                : null,
            cards: [
              for (final hijo in hijos)
                HijoSelectorItemCard(
                  nombre: hijo.nombreCompleto,
                  fotoUrl: hijo.fotoUrl,
                  inicial: hijo.nombres,
                  subtituloPill: [hijo.grado, hijo.paralelo]
                      .where((e) => e != null && e.trim().isNotEmpty)
                      .join(' - '),
                  extraBadges: [
                    HijoEstadoBadge(
                      label: '${hijo.mensualidadesPagadas} al día',
                      color: const Color(0xFF16A34A),
                    ),
                    if (hijo.mensualidadesPendientes > 0)
                      HijoEstadoBadge(
                        label:
                            '${hijo.mensualidadesPendientes} pendiente${hijo.mensualidadesPendientes == 1 ? '' : 's'}',
                        color: const Color(0xFFEF4444),
                      ),
                  ],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => MensualidadesScreen(hijo: hijo),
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
