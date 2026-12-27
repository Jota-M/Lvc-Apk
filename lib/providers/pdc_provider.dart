// lib/providers/pdc_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/pdc.dart';
import '../services/pdc_service.dart';

final pdcCuotaProvider = FutureProvider.autoDispose<PdcCuota>((ref) async {
  return PdcService.obtenerCuota();
});

final pdcOpcionesProvider =
    FutureProvider.autoDispose<List<PdcOpcionDocente>>((ref) async {
  return PdcService.obtenerOpciones();
});

class PdcListarParams {
  final int page;
  final int limit;
  final int? trimestre;
  final PdcEstado? estado;
  final String? q;

  const PdcListarParams({
    this.page = 1,
    this.limit = 20,
    this.trimestre,
    this.estado,
    this.q,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PdcListarParams &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          limit == other.limit &&
          trimestre == other.trimestre &&
          estado == other.estado &&
          q == other.q;

  @override
  int get hashCode => Object.hash(page, limit, trimestre, estado, q);
}

final pdcListaProvider = FutureProvider.autoDispose
    .family<PdcListaResponse, PdcListarParams>((ref, params) async {
  return PdcService.listar(
    page: params.page,
    limit: params.limit,
    trimestre: params.trimestre,
    estado: params.estado,
    q: params.q,
  );
});

final pdcDetalleProvider =
    FutureProvider.autoDispose.family<PdcDetalle, int>((ref, id) async {
  return PdcService.obtenerPorId(id);
});
