import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../../models/producto.dart';
import '../../../providers/catalogo_provider.dart';
import '../../../providers/carrito_provider.dart';
import '../../../widgets/producto_card.dart';
import '../../../widgets/variante_selector_sheet.dart';
import 'checkout_producto_screen.dart';
import 'mis_pedidos_producto_screen.dart';

class TiendaScreen extends ConsumerWidget {
  const TiendaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogoAsync = ref.watch(catalogoProvider);
    final categoria = ref.watch(categoriaSeleccionadaProvider);
    final cantidadCarrito = ref.watch(carritoCantidadProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tienda online'),
        actions: [
          IconButton(
            tooltip: 'Mis pedidos',
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MisPedidosProductoScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _FiltroChip(
                    label: 'Todos',
                    seleccionado: categoria == null,
                    onTap: () => ref.read(categoriaSeleccionadaProvider.notifier).state = null,
                  ),
                  ...CategoriaProducto.values.map((c) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _FiltroChip(
                      label: categoriaProductoLabel(c),
                      seleccionado: categoria == c,
                      onTap: () => ref.read(categoriaSeleccionadaProvider.notifier).state = c,
                    ),
                  )),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(catalogoProvider.future),
              child: catalogoAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => _ErrorState(onRetry: () => ref.invalidate(catalogoProvider)),
                data: (productos) {
                  if (productos.isEmpty) {
                    return const _EmptyState();
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemCount: productos.length,
                    itemBuilder: (context, index) {
                      final producto = productos[index];
                      return ProductoCard(
                        producto: producto,
                        onTap: () => VarianteSelectorSheet.mostrar(context, producto),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: cantidadCarrito == 0
          ? null
          : FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CheckoutProductoScreen()),
        ),
        icon: Badge(
          label: Text('$cantidadCarrito'),
          child: const Icon(Icons.shopping_cart_rounded),
        ),
        label: const Text('Ver carrito'),
      ),
    );
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({required this.label, required this.seleccionado, required this.onTap});

  final String label;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: seleccionado,
      onSelected: (_) => onTap(),
      selectedColor: theme.colorScheme.primary.withValues(alpha: 0.18),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
        color: seleccionado ? theme.colorScheme.primary : null,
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
              child: Text('No hay productos disponibles en esta categoría.', textAlign: TextAlign.center),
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
                  const Text('No pudimos cargar el catálogo.', textAlign: TextAlign.center),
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