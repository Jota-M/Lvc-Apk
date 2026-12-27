import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/notificacion_service.dart';

/// Contador de avisos institucionales sin leer, para el módulo "Alertas"
/// del home. El riesgo académico (ML) NO se incluye acá a propósito —
/// está en reconstrucción. Cuando vuelva a estar estable, sumar de nuevo
/// AlertaRendimientoService.contarNoLeidas() al total (ver el commit
/// anterior de este archivo para el patrón con Future.wait).
class AlertasBadgeState {
  final int noLeidasInstitucional;
  final bool isLoading;

  const AlertasBadgeState({this.noLeidasInstitucional = 0, this.isLoading = false});

  int get total => noLeidasInstitucional;

  AlertasBadgeState copyWith({int? noLeidasInstitucional, bool? isLoading}) => AlertasBadgeState(
    noLeidasInstitucional: noLeidasInstitucional ?? this.noLeidasInstitucional,
    isLoading: isLoading ?? this.isLoading,
  );
}

/// Igual que useContadorNoLeidas en la web (polling cada 5 min), pero
/// el Notifier se mezcla con WidgetsBindingObserver para pausar el timer
/// cuando la app pasa a background — en la web no hace falta porque el
/// navegador ya frena el intervalo de la pestaña inactiva, pero en
/// Flutter un Timer.periodic sigue corriendo aunque el usuario minimice.
class AlertasBadgeNotifier extends Notifier<AlertasBadgeState> with WidgetsBindingObserver {
  Timer? _pollTimer;
  bool _disposed = false;
  int _generacion = 0;
  static const _intervaloPolling = Duration(minutes: 5);

  @override
  AlertasBadgeState build() {
    _disposed = false;
    _generacion++;
    WidgetsBinding.instance.addObserver(this);
    ref.onDispose(() {
      _disposed = true;
      _generacion++;
      WidgetsBinding.instance.removeObserver(this);
      _pollTimer?.cancel();
    });
    Future.microtask(_cargar);
    _iniciarPolling();
    return const AlertasBadgeState(isLoading: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.resumed) {
      _cargar(); // refresco inmediato al volver, no esperamos al próximo tick
      _iniciarPolling();
    } else {
      _pollTimer?.cancel();
    }
  }

  void _iniciarPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_intervaloPolling, (_) => _cargar());
  }

  Future<void> _cargar() async {
    if (_disposed) return;
    final gen = _generacion;
    try {
      final noLeidas = await NotificacionService.badge();
      if (_disposed || gen != _generacion) return;
      state = state.copyWith(noLeidasInstitucional: noLeidas, isLoading: false);
    } catch (_) {
      // fallo puntual de red: no rompemos el badge, se reintenta en el próximo tick
      if (!_disposed && gen == _generacion) {
        state = state.copyWith(isLoading: false);
      }
    }
  }

  Future<void> refrescar() => _cargar();
}

final alertasBadgeProvider = NotifierProvider<AlertasBadgeNotifier, AlertasBadgeState>(
  AlertasBadgeNotifier.new,
);