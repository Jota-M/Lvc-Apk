import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/carrito_item.dart';
import '../models/producto.dart';

/// Carrito de compras — vive solo en memoria mientras el padre navega el
/// catálogo. Se vacía al confirmar el pedido o al salir de la Tienda.
/// NUNCA usar localStorage/sessionStorage (no aplica en Flutter, pero
/// dejamos la nota por si en algún momento se migra a web): todo en
/// Riverpod state.
class CarritoNotifier extends Notifier<List<CarritoItem>> {
  @override
  List<CarritoItem> build() => [];

  /// Agrega una variante al carrito. Si ya está, suma la cantidad
  /// (respetando el tope de stock disponible).
  void agregar({
    required int productoId,
    required String productoNombre,
    String? fotoUrl,
    required ProductoVariante variante,
    required double precioUnitario,
    int cantidad = 1,
  }) {
    final index = state.indexWhere((i) => i.varianteId == variante.id);
    if (index == -1) {
      state = [
        ...state,
        CarritoItem(
          productoId: productoId,
          productoNombre: productoNombre,
          fotoUrl: fotoUrl,
          variante: variante,
          cantidad: cantidad.clamp(1, variante.stockDisponible),
          precioUnitario: precioUnitario,
        ),
      ];
      return;
    }
    final actual = state[index];
    final nuevaCantidad = (actual.cantidad + cantidad).clamp(1, variante.stockDisponible);
    _reemplazar(index, actual.copyWith(cantidad: nuevaCantidad));
  }

  void actualizarCantidad(int varianteId, int cantidad) {
    final index = state.indexWhere((i) => i.varianteId == varianteId);
    if (index == -1) return;
    if (cantidad <= 0) {
      quitar(varianteId);
      return;
    }
    final tope = state[index].variante.stockDisponible;
    _reemplazar(index, state[index].copyWith(cantidad: cantidad.clamp(1, tope)));
  }

  void quitar(int varianteId) {
    state = state.where((i) => i.varianteId != varianteId).toList();
  }

  void vaciar() => state = [];

  void _reemplazar(int index, CarritoItem item) {
    final next = [...state];
    next[index] = item;
    state = next;
  }
}

final carritoProvider = NotifierProvider<CarritoNotifier, List<CarritoItem>>(CarritoNotifier.new);

final carritoTotalProvider = Provider<double>((ref) {
  final items = ref.watch(carritoProvider);
  return items.fold<double>(0, (s, i) => s + i.subtotal);
});

final carritoCantidadProvider = Provider<int>((ref) {
  final items = ref.watch(carritoProvider);
  return items.fold<int>(0, (s, i) => s + i.cantidad);
});