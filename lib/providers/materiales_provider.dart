import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/materiales.dart';
import '../services/estudiante_service.dart';

/// Temario (unidades + temas) de una materia específica.
final temarioProvider = FutureProvider.family<List<TemarioUnidad>, int>((ref, gradoMateriaId) async {
  return EstudianteService.temario(gradoMateriaId);
});

/// Materiales de una materia. Si se pasa temaId, filtra solo ese tema.
final materialesProvider =
FutureProvider.family<List<MaterialItem>, ({int asignacionDocenteId, int? temaId})>((ref, params) async {
  return EstudianteService.materiales(params.asignacionDocenteId, temaId: params.temaId);
});