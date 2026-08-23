import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/producto.dart';
import '../providers/carrito_provider.dart';

/// Selector de variante + cantidad. Cada ProductoVariante ya es una
/// combinación fija de talla/color (no son ejes independientes), así
/// que se listan como opciones directas — no como dos selectores cruzados.
class VarianteSelectorSheet extends HookConsumerWidget {
  const VarianteSelectorSheet({super.key, required this.producto});

  final Producto producto;

  static Future<void> mostrar(BuildContext context, Producto producto) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => VarianteSelectorSheet(producto: producto),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final disponibles = producto.variantesDisponibles;
    final seleccionada = useState<ProductoVariante?>(disponibles.length == 1 ? disponibles.first : null);
    final cantidad = useState(1);

    // Si cambia la variante seleccionada, recortamos la cantidad al stock.
    useEffect(() {
      if (seleccionada.value != null && cantidad.value > seleccionada.value!.stockDisponible) {
        cantidad.value = seleccionada.value!.stockDisponible;
      }
      return null;
    }, [seleccionada.value]);

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(producto.nombre, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          const SizedBox(height: 4),
          Text(
            'Bs ${producto.precioBase.toStringAsFixed(2)}',
            style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.primary, fontSize: 15),
          ),
          const SizedBox(height: 18),
          Text('Elegí una opción', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: disponibles.map((v) {
              final activa = seleccionada.value?.id == v.id;
              return ChoiceChip(
                label: Text('${v.etiqueta} (${v.stockDisponible})'),
                selected: activa,
                onSelected: (_) => seleccionada.value = v,
                selectedColor: theme.colorScheme.primary.withValues(alpha: 0.18),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: activa ? theme.colorScheme.primary : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          if (seleccionada.value != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Cantidad', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: cantidad.value > 1 ? () => cantidad.value-- : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 36,
                      child: Text(
                        '${cantidad.value}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: cantidad.value < seleccionada.value!.stockDisponible
                          ? () => cantidad.value++
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: seleccionada.value == null
                  ? null
                  : () {
                ref.read(carritoProvider.notifier).agregar(
                  productoId: producto.id,
                  productoNombre: producto.nombre,
                  fotoUrl: producto.fotoUrl,
                  variante: seleccionada.value!,
                  precioUnitario: seleccionada.value!.precio ?? producto.precioBase,
                  cantidad: cantidad.value,
                );
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${producto.nombre} agregado al carrito')),
                );
              },
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('Agregar al carrito', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}