import 'package:flutter/material.dart';
import '../models/carrito_item.dart';

class CarritoItemTile extends StatelessWidget {
  const CarritoItemTile({
    super.key,
    required this.item,
    required this.onCantidadChange,
    required this.onQuitar,
  });

  final CarritoItem item;
  final ValueChanged<int> onCantidadChange;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 52,
              height: 52,
              color: theme.colorScheme.surfaceContainerHighest,
              child: item.fotoUrl != null
                  ? Image.network(
                      item.fotoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.checkroom_rounded),
                    )
                  : const Icon(Icons.checkroom_rounded),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productoNombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  item.variante.etiqueta,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _StepperMini(
                      cantidad: item.cantidad,
                      max: item.variante.stockDisponible,
                      onChange: onCantidadChange,
                    ),
                    const Spacer(),
                    Text(
                      'Bs ${item.subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onQuitar,
            icon: const Icon(
              Icons.delete_outline,
              size: 20,
              color: Colors.redAccent,
            ),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _StepperMini extends StatelessWidget {
  const _StepperMini({
    required this.cantidad,
    required this.max,
    required this.onChange,
  });

  final int cantidad;
  final int max;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: cantidad > 1 ? () => onChange(cantidad - 1) : null,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.remove, size: 16),
            ),
          ),
          SizedBox(
            width: 22,
            child: Text(
              '$cantidad',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          InkWell(
            onTap: cantidad < max ? () => onChange(cantidad + 1) : null,
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Icon(Icons.add, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}
