// providers/calificar_examen_docente_provider.dart

import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/examen_virtual_docente.dart';
import '../services/examen_virtual_service.dart';

class CalificacionLocal {
  final double puntos;
  final String feedback;

  const CalificacionLocal({required this.puntos, this.feedback = ''});

  CalificacionLocal copyWith({double? puntos, String? feedback}) {
    return CalificacionLocal(
      puntos: puntos ?? this.puntos,
      feedback: feedback ?? this.feedback,
    );
  }
}

class CalificarExamenDocenteState {
  final int evaluacionId;
  final bool isLoading;
  final String? error;
  final List<IntentoDocenteItem> intentos;
  final String filtro; // 'todos', 'pendientes', 'completos', 'sin_iniciar'
  final String busqueda;

  final int? intentoSeleccionadoId;
  final bool cargandoDetalle;
  final DetalleIntentoDocente? detalle;
  final Map<int, CalificacionLocal> calificacionesLocales;

  final bool guardando;
  final bool reiniciando;
  final bool limpiando;

  const CalificarExamenDocenteState({
    required this.evaluacionId,
    this.isLoading = false,
    this.error,
    this.intentos = const [],
    this.filtro = 'todos',
    this.busqueda = '',
    this.intentoSeleccionadoId,
    this.cargandoDetalle = false,
    this.detalle,
    this.calificacionesLocales = const {},
    this.guardando = false,
    this.reiniciando = false,
    this.limpiando = false,
  });

  CalificarExamenDocenteState copyWith({
    int? evaluacionId,
    bool? isLoading,
    String? error,
    bool clearError = false,
    List<IntentoDocenteItem>? intentos,
    String? filtro,
    String? busqueda,
    int? intentoSeleccionadoId,
    bool clearIntentoSeleccionado = false,
    bool? cargandoDetalle,
    DetalleIntentoDocente? detalle,
    bool clearDetalle = false,
    Map<int, CalificacionLocal>? calificacionesLocales,
    bool? guardando,
    bool? reiniciando,
    bool? limpiando,
  }) {
    return CalificarExamenDocenteState(
      evaluacionId: evaluacionId ?? this.evaluacionId,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      intentos: intentos ?? this.intentos,
      filtro: filtro ?? this.filtro,
      busqueda: busqueda ?? this.busqueda,
      intentoSeleccionadoId: clearIntentoSeleccionado
          ? null
          : (intentoSeleccionadoId ?? this.intentoSeleccionadoId),
      cargandoDetalle: cargandoDetalle ?? this.cargandoDetalle,
      detalle: clearDetalle ? null : (detalle ?? this.detalle),
      calificacionesLocales: calificacionesLocales ?? this.calificacionesLocales,
      guardando: guardando ?? this.guardando,
      reiniciando: reiniciando ?? this.reiniciando,
      limpiando: limpiando ?? this.limpiando,
    );
  }

  // Filtrado reactivo de la lista de estudiantes
  List<IntentoDocenteItem> get intentosFiltrados {
    return intentos.where((item) {
      final q = busqueda.trim().toLowerCase();
      if (q.isNotEmpty) {
        final matchNombre = '${item.estudianteNombres} ${item.estudianteApellidos}'.toLowerCase().contains(q);
        final matchCodigo = item.estudianteCodigo.toLowerCase().contains(q);
        if (!matchNombre && !matchCodigo) return false;
      }

      if (filtro == 'pendientes') {
        return item.estadoIntento == 'entregado' && !item.calificadoCompleto;
      }
      if (filtro == 'completos') {
        return item.calificadoCompleto;
      }
      if (filtro == 'sin_iniciar') {
        return item.estadoIntento == 'sin_iniciar' || item.intentoId == null;
      }
      return true;
    }).toList();
  }

  // Métricas
  int get totalInscritos => intentos.length;
  int get totalEntregados => intentos.where((i) => i.estadoIntento == 'entregado').length;
  int get totalRevisados => intentos.where((i) => i.calificadoCompleto).length;
  int get totalPendientes => intentos.where((i) => i.estadoIntento == 'entregado' && !i.calificadoCompleto).length;
  int get totalSinIniciar => intentos.where((i) => i.estadoIntento == 'sin_iniciar' || i.intentoId == null).length;

  double get promedioGeneral {
    final conNota = intentos.where((i) => i.puntajeObtenido != null).toList();
    if (conNota.isEmpty) return 0;
    final suma = conNota.fold<double>(0, (acc, curr) => acc + (curr.puntajeObtenido ?? 0));
    return double.parse((suma / conNota.length).toStringAsFixed(1));
  }

  // Navegación entre estudiantes entregados
  int? get siguienteIntentoId {
    if (intentoSeleccionadoId == null) return null;
    final entregados = intentos.where((i) => i.intentoId != null && i.estadoIntento == 'entregado').toList();
    final idx = entregados.indexWhere((i) => i.intentoId == intentoSeleccionadoId);
    if (idx != -1 && idx < entregados.length - 1) {
      return entregados[idx + 1].intentoId;
    }
    return null;
  }

  int? get anteriorIntentoId {
    if (intentoSeleccionadoId == null) return null;
    final entregados = intentos.where((i) => i.intentoId != null && i.estadoIntento == 'entregado').toList();
    final idx = entregados.indexWhere((i) => i.intentoId == intentoSeleccionadoId);
    if (idx > 0) {
      return entregados[idx - 1].intentoId;
    }
    return null;
  }
}

class CalificarExamenDocenteNotifier extends StateNotifier<CalificarExamenDocenteState> {
  CalificarExamenDocenteNotifier(int evaluacionId)
      : super(CalificarExamenDocenteState(evaluacionId: evaluacionId)) {
    cargar();
  }

  Future<void> cargar() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final lista = await ExamenVirtualService.listarIntentosDocente(state.evaluacionId);
      state = state.copyWith(isLoading: false, intentos: lista);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'Error al cargar los intentos del examen: $e');
    }
  }

  void setBusqueda(String q) {
    state = state.copyWith(busqueda: q);
  }

  void setFiltro(String f) {
    state = state.copyWith(filtro: f);
  }

  Future<void> seleccionarIntento(int? intentoId) async {
    if (intentoId == null) {
      state = state.copyWith(clearIntentoSeleccionado: true, clearDetalle: true);
      return;
    }

    state = state.copyWith(intentoSeleccionadoId: intentoId, cargandoDetalle: true, clearError: true);
    try {
      final detalle = await ExamenVirtualService.obtenerDetalleIntentoDocente(intentoId);

      // Precargar buffer de calificaciones locales con las notas actuales
      final Map<int, CalificacionLocal> buffer = {};
      for (final p in detalle.preguntas) {
        if (p.respuestaId != null) {
          buffer[p.respuestaId!] = CalificacionLocal(
            puntos: p.puntajeObtenido ?? 0,
            feedback: p.retroalimentacion ?? '',
          );
        }
      }

      state = state.copyWith(
        cargandoDetalle: false,
        detalle: detalle,
        calificacionesLocales: buffer,
      );
    } catch (e) {
      state = state.copyWith(cargandoDetalle: false, error: 'Error al cargar respuestas del estudiante: $e');
    }
  }

  void actualizarPuntajeLocal(int respuestaId, double puntos, String feedback) {
    final buffer = Map<int, CalificacionLocal>.from(state.calificacionesLocales);
    buffer[respuestaId] = CalificacionLocal(puntos: puntos, feedback: feedback);
    state = state.copyWith(calificacionesLocales: buffer);
  }

  Future<bool> guardarCalificacionRespuesta(int respuestaId) async {
    final local = state.calificacionesLocales[respuestaId];
    if (local == null) return false;

    state = state.copyWith(guardando: true);
    try {
      await ExamenVirtualService.calificarRespuestaManual(
        respuestaId: respuestaId,
        puntajeObtenido: local.puntos,
        retroalimentacion: local.feedback,
      );

      // Refrescar detalle del intento y lista global de intentos
      if (state.intentoSeleccionadoId != null) {
        final detalleActualizado = await ExamenVirtualService.obtenerDetalleIntentoDocente(state.intentoSeleccionadoId!);
        state = state.copyWith(detalle: detalleActualizado);
      }
      final listaActualizada = await ExamenVirtualService.listarIntentosDocente(state.evaluacionId);
      state = state.copyWith(guardando: false, intentos: listaActualizada);
      return true;
    } catch (e) {
      state = state.copyWith(guardando: false, error: 'Error al guardar la puntuación: $e');
      return false;
    }
  }

  Future<bool> guardarTodasSubjetivas({bool pasarAlSiguiente = false}) async {
    final detalle = state.detalle;
    if (detalle == null) return false;

    state = state.copyWith(guardando: true);
    try {
      final subjetivas = detalle.preguntas.where((p) => p.esSubjetiva && p.respuestaId != null);
      for (final p in subjetivas) {
        final local = state.calificacionesLocales[p.respuestaId!] ??
            CalificacionLocal(puntos: p.puntajeObtenido ?? 0, feedback: p.retroalimentacion ?? '');

        await ExamenVirtualService.calificarRespuestaManual(
          respuestaId: p.respuestaId!,
          puntajeObtenido: local.puntos,
          retroalimentacion: local.feedback,
        );
      }

      final sigId = state.siguienteIntentoId;

      // Refrescar lista de intentos
      final lista = await ExamenVirtualService.listarIntentosDocente(state.evaluacionId);
      state = state.copyWith(intentos: lista, guardando: false);

      if (pasarAlSiguiente && sigId != null) {
        await seleccionarIntento(sigId);
      } else if (state.intentoSeleccionadoId != null) {
        final detalleActualizado = await ExamenVirtualService.obtenerDetalleIntentoDocente(state.intentoSeleccionadoId!);
        state = state.copyWith(detalle: detalleActualizado);
      }

      return true;
    } catch (e) {
      state = state.copyWith(guardando: false, error: 'Error al guardar las calificaciones: $e');
      return false;
    }
  }

  Future<bool> reiniciarIntento(int intentoId) async {
    state = state.copyWith(reiniciando: true);
    try {
      await ExamenVirtualService.reiniciarIntentoDocente(intentoId);
      final sig = state.siguienteIntentoId ?? state.anteriorIntentoId;

      final lista = await ExamenVirtualService.listarIntentosDocente(state.evaluacionId);
      state = state.copyWith(reiniciando: false, intentos: lista);

      if (sig != null) {
        await seleccionarIntento(sig);
      } else {
        await seleccionarIntento(null);
      }
      return true;
    } catch (e) {
      state = state.copyWith(reiniciando: false, error: 'Error al reiniciar el intento: $e');
      return false;
    }
  }

  Future<bool> limpiarTodosLosIntentos() async {
    state = state.copyWith(limpiando: true);
    try {
      await ExamenVirtualService.limpiarTodosIntentosDocente(state.evaluacionId);
      final lista = await ExamenVirtualService.listarIntentosDocente(state.evaluacionId);
      state = state.copyWith(
        limpiando: false,
        intentos: lista,
        clearIntentoSeleccionado: true,
        clearDetalle: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(limpiando: false, error: 'Error al limpiar todos los intentos: $e');
      return false;
    }
  }
}

final calificarExamenDocenteProvider = StateNotifierProvider.autoDispose.family<
    CalificarExamenDocenteNotifier, CalificarExamenDocenteState, int>(
  (ref, evaluacionId) => CalificarExamenDocenteNotifier(evaluacionId),
);

