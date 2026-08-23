import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/producto.dart';
import '../models/hijo_producto.dart';
import '../services/padre_producto_service.dart';

/// Filtro de categoría activo en la pantalla de catálogo. `null` = todas.
final categoriaSeleccionadaProvider = StateProvider<CategoriaProducto?>((ref) => null);

final catalogoProvider = FutureProvider<List<Producto>>((ref) async {
  final categoria = ref.watch(categoriaSeleccionadaProvider);
  return PadreProductoService.listarCatalogo(categoria: categoria);
});

/// Hijos del padre, para el selector opcional del checkout.
final hijosProductoProvider = FutureProvider<List<HijoProductoInfo>>((ref) async {
  return PadreProductoService.obtenerHijos();
});