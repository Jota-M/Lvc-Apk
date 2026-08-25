import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/mensualidad.dart';
import '../services/padre_pagos_service.dart';

/// Carga las mensualidades de un estudiante puntual.
/// Uso: ref.watch(mensualidadesProvider(estudianteId))
final mensualidadesProvider =
FutureProvider.autoDispose.family<List<Mensualidad>, int>((ref, estudianteId) async {
  return PadrePagosService.obtenerMensualidades(estudianteId);
});