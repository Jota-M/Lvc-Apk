// providers/temario_inicial_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/temario_inicial_docente.dart';
import '../services/temario_inicial_service.dart';

class TemarioInicialParams {
  final int? gradoMateriaId;
  final int? gradoId;

  const TemarioInicialParams({
    this.gradoMateriaId,
    this.gradoId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemarioInicialParams &&
          runtimeType == other.runtimeType &&
          gradoMateriaId == other.gradoMateriaId &&
          gradoId == other.gradoId;

  @override
  int get hashCode => Object.hash(gradoMateriaId, gradoId);
}

final temarioInicialProvider = FutureProvider.autoDispose
    .family<List<ActividadInicial>, TemarioInicialParams>((ref, params) async {
  return await TemarioInicialService.getActividades(
    gradoMateriaId: params.gradoMateriaId,
    gradoId: params.gradoId,
  );
});
