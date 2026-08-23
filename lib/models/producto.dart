/// Categorías del catálogo — coincide 1:1 con CategoriaProducto de la web.
enum CategoriaProducto { uniforme, deportivo, utiles, otro }

CategoriaProducto categoriaProductoFromString(String value) {
  return CategoriaProducto.values.firstWhere(
        (c) => c.name == value,
    orElse: () => CategoriaProducto.otro,
  );
}

String categoriaProductoLabel(CategoriaProducto c) => switch (c) {
  CategoriaProducto.uniforme => 'Uniforme',
  CategoriaProducto.deportivo => 'Deportivo',
  CategoriaProducto.utiles => 'Útiles escolares',
  CategoriaProducto.otro => 'Otro',
};

/// Una combinación de talla/color de un producto, con su stock propio.
/// stock_disponible ya viene calculado por el backend (stock_total - stock_reservado).
class ProductoVariante {
  final int id;
  final int productoId;
  final String? talla;
  final String? color;
  final double? precio; // null = usa el precio_base del producto
  final int stockDisponible;
  final bool activo;

  ProductoVariante({
    required this.id,
    required this.productoId,
    this.talla,
    this.color,
    this.precio,
    required this.stockDisponible,
    required this.activo,
  });

  String get etiqueta {
    final partes = [talla, color].where((e) => e != null && e.isNotEmpty).toList();
    return partes.isEmpty ? 'Único' : partes.join(' · ');
  }

  factory ProductoVariante.fromJson(Map<String, dynamic> json) => ProductoVariante(
    id: json['id'],
    productoId: json['producto_id'],
    talla: json['talla'],
    color: json['color'],
    precio: json['precio'] != null ? double.tryParse('${json['precio']}') : null,
    // COUNT/SUM de Postgres puede llegar como String.
    stockDisponible: int.tryParse('${json['stock_disponible']}') ?? 0,
    activo: json['activo'] ?? true,
  );
}

/// Producto del catálogo (uniforme/deportivo/útiles). El backend ya
/// incluye las variantes en /padre-p/productos (includeVariantes: true
/// por defecto), así que no hace falta un fetch aparte por producto.
class Producto {
  final int id;
  final String codigo;
  final CategoriaProducto categoria;
  final String nombre;
  final String? descripcion;
  final bool tieneVariantes;
  final double precioBase;
  final String? nivelNombre;
  final String? fotoUrl;
  final List<ProductoVariante> variantes;

  Producto({
    required this.id,
    required this.codigo,
    required this.categoria,
    required this.nombre,
    this.descripcion,
    required this.tieneVariantes,
    required this.precioBase,
    this.nivelNombre,
    this.fotoUrl,
    required this.variantes,
  });

  /// Variantes activas y con stock — las únicas seleccionables en el carrito.
  List<ProductoVariante> get variantesDisponibles =>
      variantes.where((v) => v.activo && v.stockDisponible > 0).toList();

  bool get sinStock => variantesDisponibles.isEmpty;

  factory Producto.fromJson(Map<String, dynamic> json) => Producto(
    id: json['id'],
    codigo: json['codigo'] ?? '',
    categoria: categoriaProductoFromString(json['categoria'] ?? 'otro'),
    nombre: json['nombre'] ?? '',
    descripcion: json['descripcion'],
    tieneVariantes: json['tiene_variantes'] ?? false,
    precioBase: double.tryParse('${json['precio_base']}') ?? 0,
    nivelNombre: json['nivel_nombre'],
    fotoUrl: json['foto_url'],
    variantes: (json['variantes'] as List? ?? [])
        .map((v) => ProductoVariante.fromJson(v as Map<String, dynamic>))
        .toList(),
  );
}