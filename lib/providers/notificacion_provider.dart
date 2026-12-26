import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/notificacion_bandeja.dart';
import '../services/notificacion_service.dart';
import 'alertas_badge_provider.dart';

/// Calca useBandeja() de la web: lista paginada + contador de no leídas +
/// marcar leído (individual y masivo) con actualización optimista.
class BandejaState {
  final List<NotificacionBandeja> notificaciones;
  final int noLeidas;
  final bool isLoading;
  final int page;
  final bool hayMas;
  final String? error;

  const BandejaState({
    this.notificaciones = const [],
    this.noLeidas = 0,
    this.isLoading = false,
    this.page = 1,
    this.hayMas = false,
    this.error,
  });

  BandejaState copyWith({
    List<NotificacionBandeja>? notificaciones,
    int? noLeidas,
    bool? isLoading,
    int? page,
    bool? hayMas,
    String? error,
    bool clearError = false,
  }) => BandejaState(
    notificaciones: notificaciones ?? this.notificaciones,
    noLeidas: noLeidas ?? this.noLeidas,
    isLoading: isLoading ?? this.isLoading,
    page: page ?? this.page,
    hayMas: hayMas ?? this.hayMas,
    error: clearError ? null : (error ?? this.error),
  );
}

class BandejaNotifier extends Notifier<BandejaState> {
  static const _limit = 20;
  bool _disposed = false;
  bool _cargando = false;

  @visibleForTesting
  Future<BandejaPagina> fetchPagina(int page, int limit) =>
      NotificacionService.misNotificaciones(page: page, limit: limit);

  @override
  BandejaState build() {
    _disposed = false;
    _cargando = false;
    ref.onDispose(() => _disposed = true);
    Future.microtask(() => _cargar(resetPage: true, esInicial: true));
    return const BandejaState(isLoading: true);
  }

  Future<void> _cargar({bool resetPage = true, bool esInicial = false}) async {
    if (_disposed) return;
    if (_cargando) return;
    _cargando = true;
    final p = resetPage ? 1 : state.page;
    state = state.copyWith(isLoading: true, page: p, clearError: true);
    try {
      final pagina = await fetchPagina(p, _limit);
      if (_disposed) return;
      state = state.copyWith(
        notificaciones: resetPage
            ? pagina.notificaciones
            : [...state.notificaciones, ...pagina.notificaciones],
        noLeidas: pagina.noLeidas,
        hayMas: pagina.notificaciones.length == _limit,
        isLoading: false,
        clearError: true,
      );
    } catch (e, st) {
      debugPrint('BandejaNotifier._cargar error: $e\n$st');
      if (!_disposed) {
        state = state.copyWith(
          isLoading: false,
          error: 'No se pudieron cargar los avisos.',
        );
      }
    } finally {
      _cargando = false;
    }
  }

  Future<void> refrescar() => _cargar();

  Future<void> cargarMas() async {
    if (!state.hayMas || state.isLoading) return;
    state = state.copyWith(page: state.page + 1);
    await _cargar(resetPage: false);
  }

  Future<void> marcarLeido(int notificacionId) async {
    try {
      await NotificacionService.marcarLeido(notificacionId);
      if (_disposed) return;
      state = state.copyWith(
        notificaciones: state.notificaciones
            .map((n) => n.notificacionId == notificacionId
            ? n.copyWith(leido: true, leidoEn: DateTime.now())
            : n)
            .toList(),
        noLeidas: state.noLeidas > 0 ? state.noLeidas - 1 : 0,
      );
      ref.read(alertasBadgeProvider.notifier).refrescar();
    } catch (_) {
      // silencioso — igual que en la web, no bloqueamos la UI por esto
    }
  }

  Future<void> marcarTodasLeidas() async {
    try {
      await NotificacionService.marcarTodasLeidas();
      if (_disposed) return;
      state = state.copyWith(
        notificaciones: state.notificaciones
            .map((n) => n.copyWith(leido: true, leidoEn: n.leidoEn ?? DateTime.now()))
            .toList(),
        noLeidas: 0,
      );
      ref.read(alertasBadgeProvider.notifier).refrescar();
    } catch (_) {
      // silencioso
    }
  }
}

final bandejaProvider = NotifierProvider<BandejaNotifier, BandejaState>(BandejaNotifier.new);

/// Detalle de un aviso puntual — se pide cada vez que se entra a la
/// pantalla, así siempre se ve la info más fresca (foto/adjunto pueden
/// tardar en subir si la notificación se acaba de mandar).
final notificacionDetalleProvider =
FutureProvider.autoDispose.family<NotificacionDetalle, int>((ref, notificacionId) async {
  return NotificacionService.obtenerDetalle(notificacionId);
});