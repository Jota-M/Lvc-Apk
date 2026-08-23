import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/pedido_producto.dart';
import '../../../services/padre_producto_service.dart';
import 'qr_pago_producto_screen.dart';

final _misPedidosProvider = FutureProvider.autoDispose<List<PedidoProducto>>((ref) async {
  return PadreProductoService.obtenerMisPedidos();
});

class MisPedidosProductoScreen extends ConsumerWidget {
  const MisPedidosProductoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidosAsync = ref.watch(_misPedidosProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mis pedidos')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(_misPedidosProvider.future),
        child: pedidosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(onRetry: () => ref.invalidate(_misPedidosProvider)),
          data: (pedidos) {
            if (pedidos.isEmpty) {
              return const _EmptyState();
            }
            final ordenados = [...pedidos]..sort((a, b) => b.fechaPedido.compareTo(a.fechaPedido));
            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 12),
              itemCount: ordenados.length,
              itemBuilder: (context, index) {
                final pedido = ordenados[index];
                return _PedidoTile(
                  pedido: pedido,
                  onTap: pedido.estado == EstadoPedidoProducto.pendientePago
                      ? () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => QrPagoProductoScreen(pedidoId: pedido.id)),
                    );
                    ref.invalidate(_misPedidosProvider);
                  }
                      : null,
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PedidoTile extends StatelessWidget {
  const _PedidoTile({required this.pedido, required this.onTap});

  final PedidoProducto pedido;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final estadoInfo = switch (pedido.estado) {
      EstadoPedidoProducto.pendientePago => (label: 'Pendiente de pago', color: Colors.orange),
      EstadoPedidoProducto.pagado => (label: 'Pagado', color: Colors.green),
      EstadoPedidoProducto.entregado => (label: 'Entregado', color: Colors.blue),
      EstadoPedidoProducto.cancelado => (label: 'Cancelado', color: Colors.grey),
      EstadoPedidoProducto.expirado => (label: 'Expirado', color: Colors.redAccent),
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pedido.codigoPedido, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    if (pedido.nombreEstudiante != null)
                      Text(
                        pedido.nombreEstudiante!,
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      )
                    else
                      Text(
                        'Compra general',
                        style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      estadoInfo.label,
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: estadoInfo.color),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('Bs ${pedido.montoTotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  if (onTap != null)
                    Text('Pagar', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: theme.colorScheme.primary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Todavía no hiciste ningún pedido en la tienda.', textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
                  const SizedBox(height: 12),
                  const Text('No pudimos cargar tus pedidos.', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: onRetry, child: const Text('Reintentar')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}