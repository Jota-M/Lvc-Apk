import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/configuracion.dart';
import '../services/configuracion_service.dart';

/// Perfil del usuario logueado — refrescar con ref.invalidate(perfilProvider).
final perfilProvider = FutureProvider<Perfil>((ref) async {
  return ConfiguracionService.obtenerPerfil();
});

/// Sesiones activas. Igual que en la web, se asume que la primera de la
/// lista es la sesión actual (el backend no manda un flag explícito).
final sesionesProvider = FutureProvider<List<Sesion>>((ref) async {
  return ConfiguracionService.obtenerSesiones();
});

/// Actividad reciente, paginada con "cargar más" (offset-based, igual que
/// el endpoint). Empieza vacío y trae la primera página al construirse.
class ActividadState {
  final List<Actividad> actividades;
  final bool isLoading;
  final bool hayMas;
  final int offset;

  const ActividadState({
    this.actividades = const [],
    this.isLoading = false,
    this.hayMas = false,
    this.offset = 0,
  });

  ActividadState copyWith({List<Actividad>? actividades, bool? isLoading, bool? hayMas, int? offset}) =>
      ActividadState(
        actividades: actividades ?? this.actividades,
        isLoading: isLoading ?? this.isLoading,
        hayMas: hayMas ?? this.hayMas,
        offset: offset ?? this.offset,
      );
}

class ActividadNotifier extends Notifier<ActividadState> {
  static const _limit = 20;

  @override
  ActividadState build() {
    _cargarPrimeraPagina();
    return const ActividadState(isLoading: true);
  }

  Future<void> _cargarPrimeraPagina() async {
    try {
      final pagina = await ConfiguracionService.obtenerActividad(limit: _limit, offset: 0);
      state = ActividadState(
        actividades: pagina.actividades,
        hayMas: pagina.hayMas,
        offset: pagina.actividades.length,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> refrescar() => _cargarPrimeraPagina();

  Future<void> cargarMas() async {
    if (!state.hayMas || state.isLoading) return;
    state = state.copyWith(isLoading: true);
    try {
      final pagina = await ConfiguracionService.obtenerActividad(limit: _limit, offset: state.offset);
      state = state.copyWith(
        actividades: [...state.actividades, ...pagina.actividades],
        hayMas: pagina.hayMas,
        offset: state.offset + pagina.actividades.length,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }
}

final actividadProvider = NotifierProvider<ActividadNotifier, ActividadState>(ActividadNotifier.new);