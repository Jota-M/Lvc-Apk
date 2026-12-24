import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../providers/carrito_provider.dart';
import '../../../providers/catalogo_provider.dart';
import '../../../services/padre_producto_service.dart';
import '../../../widgets/carrito_item_tile.dart';
import 'qr_pago_producto_screen.dart';

class CheckoutProductoScreen extends HookConsumerWidget {
  const CheckoutProductoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final carrito = ref.watch(carritoProvider);
    final total = ref.watch(carritoTotalProvider);
    final hijosAsync = ref.watch(hijosProductoProvider);
    final estudianteSeleccionado = useState<int?>(null);
    final enviando = useState(false);

    Future<void> confirmarPedido() async {
      if (carrito.isEmpty || enviando.value) return;
      enviando.value = true;
      try {
        final pedido = await PadreProductoService.crearPedido(
          items: carrito
              .map(
                (i) => {
                  'producto_variante_id': i.varianteId,
                  'cantidad': i.cantidad,
                },
              )
              .toList(),
          estudianteId: estudianteSeleccionado.value,
        );
        ref.read(carritoProvider.notifier).vaciar();
        if (!context.mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => QrPagoProductoScreen(pedidoId: pedido.id),
          ),
        );
        // El pedido ya quedó creado (pagado o no) y el carrito vacío;
        // volvemos a la Tienda sea cual sea el resultado del QR.
        if (context.mounted) Navigator.of(context).pop();
      } catch (e) {
        enviando.value = false;
        if (!context.mounted) return;
        final mensaje = e.toString().contains('Stock insuficiente')
            ? 'Uno de los productos ya no tiene stock suficiente. Revisá el carrito.'
            : 'No se pudo crear el pedido. Probá de nuevo.';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensaje)));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tu carrito')),
      body: carrito.isEmpty
          ? const Center(child: Text('Tu carrito está vacío.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              children: [
                ...carrito.map(
                  (item) => CarritoItemTile(
                    item: item,
                    onCantidadChange: (c) => ref
                        .read(carritoProvider.notifier)
                        .actualizarCantidad(item.varianteId, c),
                    onQuitar: () => ref
                        .read(carritoProvider.notifier)
                        .quitar(item.varianteId),
                  ),
                ),
                const Divider(height: 28),
                Text(
                  '¿Para quién es la compra?',
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Opcional — si no elegís a nadie, queda como compra general.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 10),
                hijosAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                  data: (hijos) {
                    if (hijos.isEmpty) return const SizedBox.shrink();
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Compra general'),
                          selected: estudianteSeleccionado.value == null,
                          onSelected: (_) =>
                              estudianteSeleccionado.value = null,
                        ),
                        ...hijos.map(
                          (h) => ChoiceChip(
                            label: Text(h.nombreCompleto),
                            selected:
                                estudianteSeleccionado.value == h.estudianteId,
                            onSelected: (_) =>
                                estudianteSeleccionado.value = h.estudianteId,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
      bottomNavigationBar: carrito.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, -3),
                    ),
                  ],
                ),
                child: FilledButton(
                  onPressed: enviando.value ? null : confirmarPedido,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: enviando.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Confirmar pedido — Bs ${total.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
    );
  }
}
