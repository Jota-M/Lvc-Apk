// providers/horario_docente_provider.dart
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/horario_docente.dart';
import '../providers/docente_provider.dart';
import '../services/api_client.dart';
import '../services/horario_docente_service.dart';

/// GET /periodo-academico/activo — necesario para filtrar el horario al
/// año/gestión actual. Es genérico (no específico de horario) así que
/// vive acá porque es el único módulo que lo necesita por ahora.
final periodoAcademicoActivoProvider = FutureProvider.autoDispose<int>((ref) async {
  final response = await ApiClient.instance.get('/periodo-academico/activo');
  final periodo = response.data['data']['periodo'] as Map<String, dynamic>;
  final id = periodo['id'];
  return id is int ? id : int.parse(id.toString());
});

/// Horario semanal del docente autenticado — combina docentePerfilProvider
/// (para el id) + periodoAcademicoActivoProvider.
final horarioDocenteProvider = FutureProvider.autoDispose<HorarioDocenteResumen>((ref) async {
  final perfil = await ref.watch(docentePerfilProvider.future);
  final periodoId = await ref.watch(periodoAcademicoActivoProvider.future);
  final celdas = await HorarioDocenteService.horarioDocente(
    docenteId: perfil.id,
    periodoAcademicoId: periodoId,
  );
  return HorarioDocenteResumen(celdas);
});