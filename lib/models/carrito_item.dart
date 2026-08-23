import 'producto.dart';

/// Ítem del carrito. Vive solo en memoria (Riverpod state) hasta que se
/// confirma el pedido — recién ahí se manda al backend como
/// { producto_variante_id, cantidad }.
class CarritoItem {
  final int productoId;
  final String productoNombre;
  final String? fotoUrl;
  final ProductoVariante variante;
  final int cantidad;
  // Resuelto al agregar al carrito: variante.precio si tiene precio propio,
  // si no el precio_base del producto (variante.precio puede venir null).
  final double precioUnitario;

  CarritoItem({
    required this.productoId,
    required this.productoNombre,
    this.fotoUrl,
    required this.variante,
    required this.cantidad,
    required this.precioUnitario,
  });

  double get subtotal => precioUnitario * cantidad;

  /// Clave única del ítem dentro del carrito (por variante, no por producto,
  /// porque dos tallas del mismo producto son ítems distintos).
  int get varianteId => variante.id;

  CarritoItem copyWith({int? cantidad}) => CarritoItem(
    productoId: productoId,
    productoNombre: productoNombre,
    fotoUrl: fotoUrl,
    variante: variante,
    cantidad: cantidad ?? this.cantidad,
    precioUnitario: precioUnitario,
  );
}