// providers/temario_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/temario_docente.dart';
import '../services/temario_docente_service.dart';

/// GET /materiales/unidades/temario/:grado_materia_id, ya agrupado en árbol.
final temarioDocenteProvider =
FutureProvider.autoDispose.family<List<UnidadTemario>, int>((ref, gradoMateriaId) async {
  final filas = await TemarioDocenteService.getTemario(gradoMateriaId: gradoMateriaId);
  return UnidadTemario.agrupar(filas);
});