import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/hijo.dart';
import '../services/pago_service.dart';

/// Carga la lista de hijos del padre logueado.
/// Se puede refrescar con `ref.invalidate(hijosProvider)` (ej. pull-to-refresh).
final hijosProvider = FutureProvider<List<Hijo>>((ref) async {
  return PagoService.obtenerHijos();
});