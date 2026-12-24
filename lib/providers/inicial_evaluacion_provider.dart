// providers/inicial_evaluacion_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/inicial_evaluacion_docente.dart';
import '../services/inicial_evaluacion_service.dart';

final nivelesLogroProvider = FutureProvider<List<NivelLogro>>((ref) async {
  return await InicialEvaluacionService.getNivelesLogro();
});

class MatrizCotejoParams {
  final int paraleloId;
  final int periodoId;
  final int? gradoMateriaId;

  const MatrizCotejoParams({
    required this.paraleloId,
    required this.periodoId,
    this.gradoMateriaId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MatrizCotejoParams &&
          runtimeType == other.runtimeType &&
          paraleloId == other.paraleloId &&
          periodoId == other.periodoId &&
          gradoMateriaId == other.gradoMateriaId;

  @override
  int get hashCode => Object.hash(paraleloId, periodoId, gradoMateriaId);
}

final matrizCotejoProvider = FutureProvider.autoDispose
    .family<MatrizCotejoData, MatrizCotejoParams>((ref, params) async {
  return await InicialEvaluacionService.getMatrizCotejo(
    paraleloId: params.paraleloId,
    periodoId: params.periodoId,
    gradoMateriaId: params.gradoMateriaId,
  );
});

class InformesInicialParams {
  final int paraleloId;
  final int periodoId;

  const InformesInicialParams({
    required this.paraleloId,
    required this.periodoId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InformesInicialParams &&
          runtimeType == other.runtimeType &&
          paraleloId == other.paraleloId &&
          periodoId == other.periodoId;

  @override
  int get hashCode => Object.hash(paraleloId, periodoId);
}

final informesInicialProvider = FutureProvider.autoDispose
    .family<List<InformeCualitativo>, InformesInicialParams>((ref, params) async {
  return await InicialEvaluacionService.getInformesParalelo(
    paraleloId: params.paraleloId,
    periodoId: params.periodoId,
  );
});
