import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/hijo.dart';
import '../services/padre_pagos_service.dart';

/// Carga la lista de hijos del padre logueado.
/// Se puede refrescar con `ref.invalidate(hijosProvider)` (ej. pull-to-refresh).
final hijosProvider = FutureProvider.autoDispose<List<Hijo>>((ref) async {
  return PadrePagosService.obtenerHijos();
});