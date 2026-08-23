import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/hijo_transporte.dart';
import '../models/cuota_transporte.dart';
import '../services/padre_transporte_service.dart';

/// Carga los hijos del padre que tienen una asignación de transporte
/// activa. Puede venir vacío si ninguno usa el transporte del colegio.
final hijosTransporteProvider = FutureProvider<List<HijoTransporte>>((ref) async {
  return PadreTransporteService.obtenerHijos();
});

/// Carga las cuotas de transporte de un estudiante puntual.
/// Uso: ref.watch(cuotasTransporteProvider(estudianteId))
final cuotasTransporteProvider =
FutureProvider.family<List<CuotaTransporte>, int>((ref, estudianteId) async {
  return PadreTransporteService.obtenerCuotas(estudianteId);
});