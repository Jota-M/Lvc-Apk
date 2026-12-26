import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/hijos_provider.dart';
import '../../../providers/transporte_provider.dart';
import '../../../services/padre_producto_service.dart';
import '../../../widgets/selector_hijos_layout.dart';
import 'hijos_screen.dart';
import 'tienda_screen.dart';
import 'transporte_screen.dart';

/// Cuenta pedidos pendiente_pago de la tienda, solo para el badge de esta
/// pantalla — liviano a propósito (no trae detalle ni ítems).
final _pedidosPendientesProductoProvider = FutureProvider.autoDispose<int>((ref) async {
  final pedidos = await PadreProductoService.obtenerMisPedidos(estado: 'pendiente_pago');
  return pedidos.length;
});

/// Punto de entrada del módulo de Pagos con el mismo lenguaje visual curvo
/// de los selectores de hijos (Mensualidad / Transporte / Tienda online).
class PagosScreen extends ConsumerWidget {
  const PagosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = SelectorHijosPalette.of(context);

    final mensualidadesAsync = ref.watch(hijosProvider);
    final transporteAsync = ref.watch(hijosTransporteProvider);
    final pedidosPendientesAsync = ref.watch(_pedidosPendientesProductoProvider);

    final pendientesMensualidad = mensualidadesAsync.maybeWhen(
      data: (hijos) => hijos.fold<int>(0, (s, h) => s + h.mensualidadesPendientes),
      orElse: () => null,
    );
    final pendientesTransporte = transporteAsync.maybeWhen(
      data: (hijos) => hijos.fold<int>(0, (s, h) => s + h.cuotasPendientes),
      orElse: () => null,
    );
    final pendientesTienda = pedidosPendientesAsync.maybeWhen(
      data: (n) => n,
      orElse: () => null,
    );

    final badgeMensualidad = _badgeDe(
      pendientesMensualidad,
      unidad: 'pendiente',
      accentColor: p.accent,
    );
    final badgeTransporte = _badgeDe(
      pendientesTransporte,
      unidad: 'pendiente',
      accentColor: const Color(0xFF0EA5E9),
    );
    final badgeTienda = _badgeDe(
      pendientesTienda,
      unidad: 'pedido',
      accentColor: const Color(0xFFF97316),
      soloSiPendiente: true,
    );

    return SelectorHijosLayout(
      tituloHeader: 'Pagos',
      subtitulo: 'Consultá y administrá los pagos de tus hijos de forma segura.',
      emblemTopIcon: Icons.account_balance_wallet_rounded,
      emblemBaseIcon: Icons.credit_card_rounded,
      headerBadgeIcon: Icons.payments_rounded,
      child: SelectorHijosListBody(
        seccionTitulo: 'Opciones de pago',
        seccionIcon: Icons.payments_rounded,
        contadorLabel: '3 servicios',
        cards: [
          HijoSelectorItemCard(
            nombre: 'Mensualidad',
            subtituloTexto: 'Colegiatura y cuotas escolares',
            avatarFallbackIcon: Icons.credit_card_rounded,
            accentOverride: p.accent,
            extraBadges: [if (badgeMensualidad != null) badgeMensualidad],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HijosScreen()),
            ),
          ),
          HijoSelectorItemCard(
            nombre: 'Transporte',
            subtituloTexto: 'Cuotas del transporte escolar',
            avatarFallbackIcon: Icons.directions_bus_filled_rounded,
            accentOverride: const Color(0xFF0EA5E9),
            extraBadges: [if (badgeTransporte != null) badgeTransporte],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TransporteScreen()),
            ),
          ),
          HijoSelectorItemCard(
            nombre: 'Tienda online',
            subtituloTexto: 'Uniformes y deportivos',
            avatarFallbackIcon: Icons.storefront_rounded,
            accentOverride: const Color(0xFFF97316),
            extraBadges: [if (badgeTienda != null) badgeTienda],
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TiendaScreen()),
            ),
          ),
        ],
        footerWidget: const _SeguridadBanner(),
      ),
    );
  }

  static Widget? _badgeDe(
    int? cantidad, {
    required String unidad,
    required Color accentColor,
    bool soloSiPendiente = false,
  }) {
    if (cantidad == null) return null;
    if (cantidad == 0) {
      if (soloSiPendiente) return null;
      return const HijoEstadoBadge(
        label: 'Al día',
        color: Color(0xFF16A34A),
        conPunto: true,
      );
    }
    final plural = cantidad == 1 ? unidad : '${unidad}s';
    return HijoEstadoBadge(
      label: '$cantidad $plural',
      color: accentColor,
      conPunto: true,
    );
  }
}

class _SeguridadBanner extends StatelessWidget {
  const _SeguridadBanner();

  @override
  Widget build(BuildContext context) {
    final p = SelectorHijosPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.cardBg.withValues(alpha: p.isDark ? 0.92 : 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? 0.18 : 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.verified_user_outlined,
              size: 20,
              color: p.isDark ? p.accent : p.accentDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pagos 100% seguros',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: p.titleColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tus transacciones están protegidas con encriptación de nivel bancario.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: p.subtitleColor,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: p.subtitleColor.withValues(alpha: 0.65),
          ),
        ],
      ),
    );
  }
}
