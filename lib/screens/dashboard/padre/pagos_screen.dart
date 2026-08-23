import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/transporte_provider.dart';
import '../../../providers/hijos_provider.dart';
import '../../../services/padre_producto_service.dart';
import 'hijos_screen.dart';
import 'transporte_screen.dart';
import 'tienda_screen.dart';

/// Cuenta pedidos pendiente_pago de la tienda, solo para el badge de esta
/// pantalla — liviano a propósito (no trae detalle ni ítems).
final _pedidosPendientesProductoProvider = FutureProvider.autoDispose<int>((ref) async {
  final pedidos = await PadreProductoService.obtenerMisPedidos(estado: 'pendiente_pago');
  return pedidos.length;
});

/// Punto de entrada del módulo de Pagos. Antes esto era HijosScreen
/// directo (solo mensualidad) — ahora es un selector de 3 vías de pago;
/// cada una mantiene su propio flujo completo (hijos → cuotas/catálogo → QR).
class PagosScreen extends ConsumerWidget {
  const PagosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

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

    return Scaffold(
      appBar: AppBar(title: const Text('Pagos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _HeaderCard(primary: primary, isDark: isDark),
          const SizedBox(height: 18),
          _OpcionPagoCard(
            icon: Icons.credit_card_rounded,
            color: primary,
            titulo: 'Mensualidad',
            subtitulo: 'Colegiatura y cuotas escolares',
            badge: _badgeDe(pendientesMensualidad, unidad: 'pendiente'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HijosScreen()),
            ),
          ),
          const SizedBox(height: 14),
          _OpcionPagoCard(
            icon: Icons.directions_bus_filled_rounded,
            color: const Color(0xFF0EA5E9),
            titulo: 'Transporte',
            subtitulo: 'Cuotas del transporte escolar',
            badge: _badgeDe(pendientesTransporte, unidad: 'pendiente'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TransporteScreen()),
            ),
          ),
          const SizedBox(height: 14),
          _OpcionPagoCard(
            icon: Icons.storefront_rounded,
            color: const Color(0xFFF97316),
            titulo: 'Tienda online',
            subtitulo: 'Uniformes y deportivos',
            badge: _badgeDe(pendientesTienda, unidad: 'pedido', soloSiPendiente: true),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TiendaScreen()),
            ),
          ),
          const SizedBox(height: 22),
          _SeguridadBanner(isDark: isDark),
        ],
      ),
    );
  }

  /// null mientras carga (no se muestra badge todavía), "Al día" si no hay
  /// pendientes, o "N pendientes" si hay. `soloSiPendiente` oculta el
  /// badge por completo cuando no hay nada pendiente (caso Tienda: no
  /// tiene sentido un "al día" para compras puntuales).
  static _BadgeInfo? _badgeDe(int? cantidad, {required String unidad, bool soloSiPendiente = false}) {
    if (cantidad == null) return null;
    if (cantidad == 0) {
      return soloSiPendiente ? null : const _BadgeInfo(label: 'Al día', esPendiente: false);
    }
    final plural = cantidad == 1 ? unidad : '${unidad}s';
    return _BadgeInfo(label: '$cantidad $plural', esPendiente: true);
  }
}

class _BadgeInfo {
  const _BadgeInfo({required this.label, required this.esPendiente});
  final String label;
  final bool esPendiente;
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.primary, required this.isDark});

  final Color primary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: isDark ? 0.22 : 0.14),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(Icons.account_balance_wallet_rounded, color: primary, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gestioná tus pagos', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: theme.colorScheme.onSurface)),
              const SizedBox(height: 2),
              Text(
                'Consultá y administrá los pagos de tus hijos de forma segura.',
                style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OpcionPagoCard extends StatelessWidget {
  const _OpcionPagoCard({
    required this.icon,
    required this.color,
    required this.titulo,
    required this.subtitulo,
    required this.badge,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String titulo;
  final String subtitulo;
  final _BadgeInfo? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Color.alphaBlend(color.withValues(alpha: isDark ? 0.07 : 0.05), theme.colorScheme.surface),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: isDark ? 0.45 : 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.22 : 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: theme.colorScheme.onSurface)),
                    const SizedBox(height: 3),
                    Text(
                      subtitulo,
                      style: TextStyle(fontSize: 12.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 9),
                      _BadgePill(info: badge!, color: color),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.arrow_forward_rounded, size: 19, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.info, required this.color});

  final _BadgeInfo info;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pillColor = info.esPendiente ? color : Colors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: pillColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: pillColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            info.label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: pillColor),
          ),
        ],
      ),
    );
  }
}

class _SeguridadBanner extends StatelessWidget {
  const _SeguridadBanner({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_user_outlined, size: 22, color: theme.colorScheme.onSurface.withValues(alpha: 0.7)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pagos 100% seguros', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: theme.colorScheme.onSurface)),
                const SizedBox(height: 2),
                Text(
                  'Tus transacciones están protegidas con encriptación de nivel bancario.',
                  style: TextStyle(fontSize: 11.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
          Icon(Icons.lock_outline_rounded, size: 18, color: theme.colorScheme.onSurface.withValues(alpha: 0.45)),
        ],
      ),
    );
  }
}