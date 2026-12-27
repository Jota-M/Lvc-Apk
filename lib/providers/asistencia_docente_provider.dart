// providers/asistencia_docente_provider.dart
import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/asistencia_docente.dart';
import '../services/asistencia_docente_service.dart';
import '../utils/date_utils.dart';

String _hoy() => DateUtilsBolivia.hoyIso();

/// Fecha seleccionada en la pantalla "Mis materias del día".
/// Compartida entre la lista y el detalle vía query param, igual que en la web.
final fechaAsistenciaProvider = StateProvider<String>((ref) => _hoy());

/// Filtro para mostrar únicamente las materias con clase programada ese día.
final soloDelDiaAsistenciaProvider = StateProvider<bool>((ref) => true);

/// GET /asistencia/mis-asignaciones para una fecha dada.
final misAsignacionesProvider =
    FutureProvider.autoDispose.family<List<AsignacionDocente>, String>((ref, fecha) async {
  final soloDelDia = ref.watch(soloDelDiaAsistenciaProvider);
  return AsistenciaDocenteService.misAsignaciones(
    fecha: fecha,
    soloDelDia: soloDelDia,
  );
});

/// ── Pase de lista ───────────────────────────────────────────────────────
/// Estado local mientras el docente marca la lista, antes de guardar.
/// No usamos FutureProvider acá porque el usuario edita el estado en
/// pantalla (marcaciones) antes de que exista un solo request que lo refleje.
class ListaDiaState {
  final bool isLoading;
  final bool isSaving;
  final List<EstudianteDia> lista;
  final Map<int, RegistroMasivoItem> marcaciones; // key: matricula_id
  final bool? tieneClaseProgramada;
  final String? mensajeHorario;
  final List<String> diasPermitidos;
  final String? horariosDia;
  final String? aulaDia;
  final String? error;

  ListaDiaState({
    this.isLoading = false,
    this.isSaving = false,
    this.lista = const [],
    this.marcaciones = const {},
    this.tieneClaseProgramada,
    this.mensajeHorario,
    this.diasPermitidos = const [],
    this.horariosDia,
    this.aulaDia,
    this.error,
  });

  bool get sinClaseProgramada => tieneClaseProgramada == false;
  int get marcados => marcaciones.length;
  int get porcentajeCompletado =>
      lista.isEmpty ? 0 : ((marcados / lista.length) * 100).round();

  ListaDiaState copyWith({
    bool? isLoading,
    bool? isSaving,
    List<EstudianteDia>? lista,
    Map<int, RegistroMasivoItem>? marcaciones,
    bool? tieneClaseProgramada,
    String? mensajeHorario,
    List<String>? diasPermitidos,
    String? horariosDia,
    String? aulaDia,
    String? error,
  }) {
    return ListaDiaState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      lista: lista ?? this.lista,
      marcaciones: marcaciones ?? this.marcaciones,
      tieneClaseProgramada: tieneClaseProgramada ?? this.tieneClaseProgramada,
      mensajeHorario: mensajeHorario ?? this.mensajeHorario,
      diasPermitidos: diasPermitidos ?? this.diasPermitidos,
      horariosDia: horariosDia ?? this.horariosDia,
      aulaDia: aulaDia ?? this.aulaDia,
      error: error,
    );
  }
}

class ListaDiaNotifier extends StateNotifier<ListaDiaState> {
  ListaDiaNotifier() : super(ListaDiaState());

  Future<void> cargar(int asignacionId, String fecha) async {
    state = ListaDiaState(isLoading: true);
    try {
      final res = await AsistenciaDocenteService.listaDia(
        asignacionDocenteId: asignacionId,
        fecha: fecha,
      );
      // Pre-cargamos las marcaciones ya guardadas y los permisos aprobados
      // para no perder el trabajo previo ni las justificaciones vigentes.
      final marcaciones = <int, RegistroMasivoItem>{};
      for (final est in res.lista) {
        if (est.estado != null || est.tienePermisoAprobado) {
          final estadoFinal = est.estado ?? EstadoAsistencia.justificado;
          marcaciones[est.matriculaId] = RegistroMasivoItem(
            matriculaId: est.matriculaId,
            estado: estadoFinal,
            solicitudPermisoId: est.solicitudPermisoId ?? est.permisoId,
            justificacion: est.justificacion,
            observaciones: est.observaciones,
          );
        }
      }
      state = ListaDiaState(
        lista: res.lista,
        marcaciones: marcaciones,
        tieneClaseProgramada: res.tieneClaseProgramada,
        mensajeHorario: res.mensajeHorario,
        diasPermitidos: res.diasPermitidos,
        horariosDia: res.horariosDia,
        aulaDia: res.aulaDia,
      );
    } catch (e) {
      state = ListaDiaState(error: 'No se pudo cargar la lista: $e');
    }
  }

  void marcar(int matriculaId, {EstadoAsistencia? estado, String? observaciones}) {
    final actuales = Map<int, RegistroMasivoItem>.from(state.marcaciones);
    if (estado == null) {
      actuales.remove(matriculaId);
    } else {
      final previo = actuales[matriculaId];
      EstudianteDia? est;
      for (final item in state.lista) {
        if (item.matriculaId == matriculaId) {
          est = item;
          break;
        }
      }
      final esJustificado = estado == EstadoAsistencia.justificado;
      actuales[matriculaId] = RegistroMasivoItem(
        matriculaId: matriculaId,
        estado: estado,
        solicitudPermisoId: esJustificado
            ? (previo?.solicitudPermisoId ?? est?.solicitudPermisoId ?? est?.permisoId)
            : null,
        justificacion: esJustificado
            ? (previo?.justificacion ?? est?.justificacion)
            : null,
        observaciones: observaciones ?? previo?.observaciones,
      );
    }
    state = state.copyWith(marcaciones: actuales);
  }

  void marcarTodos(EstadoAsistencia estado) {
    final actuales = <int, RegistroMasivoItem>{};
    for (final est in state.lista) {
      final previo = state.marcaciones[est.matriculaId];
      final protegidoPorPermiso = est.tienePermisoAprobado ||
          (previo?.estado == EstadoAsistencia.justificado &&
              previo?.solicitudPermisoId != null);
      if (protegidoPorPermiso) {
        actuales[est.matriculaId] = RegistroMasivoItem(
          matriculaId: est.matriculaId,
          estado: EstadoAsistencia.justificado,
          solicitudPermisoId:
              previo?.solicitudPermisoId ?? est.solicitudPermisoId ?? est.permisoId,
          justificacion: previo?.justificacion ?? est.justificacion,
          observaciones: previo?.observaciones ?? est.observaciones,
        );
      } else {
        actuales[est.matriculaId] = RegistroMasivoItem(
          matriculaId: est.matriculaId,
          estado: estado,
          observaciones: previo?.observaciones,
        );
      }
    }
    state = state.copyWith(marcaciones: actuales);
  }

  Future<bool> guardar(int asignacionId, String fecha) async {
    if (state.sinClaseProgramada) {
      state = state.copyWith(
        error: state.mensajeHorario ??
            'No se puede registrar asistencia en un día sin clase programada.',
      );
      return false;
    }
    state = state.copyWith(isSaving: true);
    try {
      await AsistenciaDocenteService.registrarMasivo(
        asignacionDocenteId: asignacionId,
        fecha: fecha,
        registros: state.marcaciones.values.toList(),
      );
      state = state.copyWith(isSaving: false);
      return true;
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response?.data['message']?.toString())
          : null;
      state = state.copyWith(
        isSaving: false,
        error: msg ?? 'No se pudo guardar la asistencia.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(isSaving: false, error: 'No se pudo guardar: $e');
      return false;
    }
  }
}

final listaDiaProvider =
    StateNotifierProvider.autoDispose<ListaDiaNotifier, ListaDiaState>((ref) {
  return ListaDiaNotifier();
});

/// ── Resumen de clase ────────────────────────────────────────────────────
/// family + un "tick" para poder forzar recarga después de guardar el pase
/// de lista, sin acoplar el provider a un StateNotifier innecesario.
final reporteClaseProvider =
    FutureProvider.autoDispose.family<ReporteClase, int>((ref, asignacionId) async {
  return AsistenciaDocenteService.reporteClase(asignacionId);
});

/// ── Permisos pendientes de una asignación ───────────────────────────────
final permisosPendientesProvider =
    FutureProvider.autoDispose.family<List<SolicitudPermiso>, int>((ref, asignacionId) async {
  return AsistenciaDocenteService.permisos(
    asignacionDocenteId: asignacionId,
    estado: 'pendiente',
  );
});

/// ── Vista semanal (sábana) ──────────────────────────────────────────────
/// Clave inmutable con igualdad por valor para evitar bucles de peticiones
/// en `FutureProvider.family`.
class AsistenciaSemanalParam {
  final int asignacionId;
  final String fechaInicio;
  final String fechaFin;

  const AsistenciaSemanalParam({
    required this.asignacionId,
    required this.fechaInicio,
    required this.fechaFin,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AsistenciaSemanalParam &&
          asignacionId == other.asignacionId &&
          fechaInicio == other.fechaInicio &&
          fechaFin == other.fechaFin;

  @override
  int get hashCode => Object.hash(asignacionId, fechaInicio, fechaFin);
}

class AsistenciaSemanalData {
  final List<EstudianteDia> estudiantes;
  final Map<int, Map<String, AsistenciaRegistro>> mapa;
  final List<String> diasPermitidos;

  const AsistenciaSemanalData({
    required this.estudiantes,
    required this.mapa,
    this.diasPermitidos = const [],
  });
}

final asistenciaSemanalProvider = FutureProvider.autoDispose
    .family<AsistenciaSemanalData, AsistenciaSemanalParam>((ref, param) async {
  final results = await Future.wait<dynamic>([
    AsistenciaDocenteService.listaDia(
      asignacionDocenteId: param.asignacionId,
      fecha: param.fechaInicio,
    ),
    AsistenciaDocenteService.listarRango(
      asignacionDocenteId: param.asignacionId,
      fechaInicio: param.fechaInicio,
      fechaFin: param.fechaFin,
      limit: 1000,
    ),
  ]);

  final resLista = results[0] as ListaDiaResponse;
  final registros = results[1] as List<AsistenciaRegistro>;

  final mapa = <int, Map<String, AsistenciaRegistro>>{};
  for (final reg in registros) {
    final fechaNorm = normalizarFechaIso(reg.fecha);
    mapa.putIfAbsent(reg.matriculaId, () => {})[fechaNorm] = reg;
  }

  // Sincroniza por si getListaDia devuelve marcación del lunes no presente en el rango.
  for (final est in resLista.lista) {
    if (est.estado != null) {
      final delEst = mapa.putIfAbsent(est.matriculaId, () => {});
      if (!delEst.containsKey(param.fechaInicio)) {
        delEst[param.fechaInicio] = AsistenciaRegistro(
          id: est.id ?? 0,
          matriculaId: est.matriculaId,
          asignacionDocenteId: param.asignacionId,
          fecha: param.fechaInicio,
          estado: est.estado!,
          solicitudPermisoId: est.solicitudPermisoId,
          justificacion: est.justificacion,
          horaMarcacion: est.horaMarcacion ?? '',
          observaciones: est.observaciones,
        );
      }
    }
  }

  return AsistenciaSemanalData(
    estudiantes: resLista.lista,
    mapa: mapa,
    diasPermitidos: resLista.diasPermitidos,
  );
});
