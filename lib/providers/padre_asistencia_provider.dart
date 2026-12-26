import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'dart:io';
import '../models/padre_asistencia.dart';
import '../services/padre_asistencia_service.dart';

/// Resumen de asistencia por materia de un hijo (matriculaId como key).
final resumenAsistenciaHijoProvider =
FutureProvider.family<ResumenAsistenciaHijo, int>((ref, matriculaId) async {
  return PadreAsistenciaService.resumen(matriculaId);
});

/// Filtros del historial, uno por matriculaId — así cada hijo conserva
/// su propia página/filtro si el padre entra y sale de la pantalla.
class FiltrosHistorial {
  final int page;
  final String? estado;
  final int? asignacionDocenteId;

  const FiltrosHistorial({this.page = 1, this.estado, this.asignacionDocenteId});

  FiltrosHistorial copyWith({int? page, String? estado, bool limpiarEstado = false, int? asignacionDocenteId}) {
    return FiltrosHistorial(
      page: page ?? this.page,
      estado: limpiarEstado ? null : (estado ?? this.estado),
      asignacionDocenteId: asignacionDocenteId ?? this.asignacionDocenteId,
    );
  }
}

final filtrosHistorialHijoProvider =
StateProvider.family<FiltrosHistorial, int>((ref, matriculaId) => const FiltrosHistorial());

/// Historial paginado de asistencia de un hijo, atado a sus filtros
/// actuales — se refresca solo cuando cambian filtros o matriculaId.
final historialAsistenciaHijoProvider =
FutureProvider.family<HistorialAsistenciaResponse, int>((ref, matriculaId) async {
  final filtros = ref.watch(filtrosHistorialHijoProvider(matriculaId));
  return PadreAsistenciaService.historial(
    matriculaId: matriculaId,
    page: filtros.page,
    estado: filtros.estado,
    asignacionDocenteId: filtros.asignacionDocenteId,
  );
});

/// Filtro de estado de permisos, uno por estudianteId.
final filtroEstadoPermisosHijoProvider = StateProvider.family<String?, int>((ref, estudianteId) => null);

/// Permisos de un hijo (estudianteId como key), atados a su filtro de estado.
final permisosHijoProvider =
FutureProvider.family<PermisosHijoResponse, int>((ref, estudianteId) async {
  final estado = ref.watch(filtroEstadoPermisosHijoProvider(estudianteId));
  return PadreAsistenciaService.permisos(estudianteId: estudianteId, estado: estado);
});

/// Materias programadas del hijo para una fecha específica según su horario.
final materiasDiaHijoProvider = FutureProvider.autoDispose
    .family<MateriasDiaResponse, ({int estudianteId, String fecha})>(
  (ref, arg) async {
    return PadreAsistenciaService.materiasDia(
      estudianteId: arg.estudianteId,
      fecha: arg.fecha,
    );
  },
);

/// Detalle + historial de auditoría de un permiso puntual.
final detallePermisoProvider =
FutureProvider.family<(SolicitudPermisoHijo, List<HistorialPermisoItem>), int>((ref, id) async {
  return PadreAsistenciaService.detallePermiso(id);
});

/// Notifier para crear/cancelar permisos — expone estado de envío para
/// que la UI (modal, botón cancelar) muestre loading sin duplicar lógica.
class PermisoActionsNotifier extends StateNotifier<bool> {
  PermisoActionsNotifier(this.ref) : super(false);

  final Ref ref;
  String? ultimoError;

  Future<bool> crear(CrearPermisoDTO dto, {File? archivo, required int estudianteId}) async {
    ultimoError = null;
    state = true;
    try {
      await PadreAsistenciaService.crearPermiso(dto, archivo: archivo);
      ref.invalidate(permisosHijoProvider(estudianteId));
      return true;
    } on DioException catch (e) {
      ultimoError = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : null;
      return false;
    } catch (e) {
      ultimoError = e.toString();
      return false;
    } finally {
      state = false;
    }
  }

  Future<bool> cancelar(int solicitudId, {required int estudianteId}) async {
    ultimoError = null;
    state = true;
    try {
      await PadreAsistenciaService.cancelarPermiso(solicitudId);
      ref.invalidate(permisosHijoProvider(estudianteId));
      return true;
    } on DioException catch (e) {
      ultimoError = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : null;
      return false;
    } catch (e) {
      ultimoError = e.toString();
      return false;
    } finally {
      state = false;
    }
  }
}

final permisoActionsProvider = StateNotifierProvider<PermisoActionsNotifier, bool>((ref) {
  return PermisoActionsNotifier(ref);
});