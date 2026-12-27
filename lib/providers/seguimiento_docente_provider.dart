// lib/providers/seguimiento_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/asistencia_docente.dart';
import '../models/seguimiento_docente.dart';
import '../services/asistencia_docente_service.dart';
import '../services/seguimiento_docente_service.dart';

final asignacionesSeguimientoProvider =
    FutureProvider.autoDispose<List<AsignacionDocente>>((ref) async {
  return AsistenciaDocenteService.misAsignaciones(soloDelDia: false);
});

final categoriasObservacionProvider =
    FutureProvider.autoDispose<List<CategoriaObservacion>>((ref) async {
  return SeguimientoDocenteService.getCategorias();
});

final plantillasObservacionProvider =
    FutureProvider.autoDispose<List<PlantillaObservacion>>((ref) async {
  return SeguimientoDocenteService.getPlantillas();
});

class ResumenAsignacionParams {
  final int asignacionDocenteId;
  final int? periodoAcademicoId;

  const ResumenAsignacionParams({
    required this.asignacionDocenteId,
    this.periodoAcademicoId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumenAsignacionParams &&
          runtimeType == other.runtimeType &&
          asignacionDocenteId == other.asignacionDocenteId &&
          periodoAcademicoId == other.periodoAcademicoId;

  @override
  int get hashCode => Object.hash(asignacionDocenteId, periodoAcademicoId);
}

final resumenSeguimientoAsignacionProvider = FutureProvider.autoDispose
    .family<List<ResumenEstudianteAsignacion>, ResumenAsignacionParams>(
        (ref, params) async {
  return SeguimientoDocenteService.getResumenPorAsignacion(
    asignacionDocenteId: params.asignacionDocenteId,
    periodoAcademicoId: params.periodoAcademicoId,
  );
});

class LineaTiempoParams {
  final int matriculaId;
  final int? periodoAcademicoId;

  const LineaTiempoParams({
    required this.matriculaId,
    this.periodoAcademicoId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LineaTiempoParams &&
          runtimeType == other.runtimeType &&
          matriculaId == other.matriculaId &&
          periodoAcademicoId == other.periodoAcademicoId;

  @override
  int get hashCode => Object.hash(matriculaId, periodoAcademicoId);
}

final lineaTiempoEstudianteProvider = FutureProvider.autoDispose
    .family<List<LineaTiempoItem>, LineaTiempoParams>((ref, params) async {
  return SeguimientoDocenteService.getLineaTiempo(
    matriculaId: params.matriculaId,
    periodoAcademicoId: params.periodoAcademicoId,
  );
});

final padresWhatsAppProvider = FutureProvider.autoDispose
    .family<List<PadreWhatsAppInfo>, int>((ref, matriculaId) async {
  return SeguimientoDocenteService.obtenerPadresWhatsApp(matriculaId);
});
