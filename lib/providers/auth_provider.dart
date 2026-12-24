import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';
import 'hijos_provider.dart';
import 'mensualidades_provider.dart';
import 'estudiante_provider.dart';
import 'docente_provider.dart';
import 'materias_provider.dart';
import 'notas_provider.dart';
import 'asistencia_provider.dart';
import 'horario_provider.dart';
import 'tareas_provider.dart';
import 'qr_provider.dart';
import 'qr_multi_provider.dart';
import 'qr_familiar_provider.dart';
import 'padre_notas_provider.dart';

class AuthState {
  final Usuario? usuario;
  final bool inicializando;
  final bool cargando;
  final String? error;

  const AuthState({
    this.usuario,
    this.inicializando = false,
    this.cargando = false,
    this.error,
  });

  bool get autenticado => usuario != null;

  AuthState copyWith({
    Usuario? usuario,
    bool? inicializando,
    bool? cargando,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      usuario: usuario ?? this.usuario,
      inicializando: inicializando ?? this.inicializando,
      cargando: cargando ?? this.cargando,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restaurarSesion();
    return const AuthState(inicializando: true, cargando: false);
  }

  Future<void> _restaurarSesion() async {
    final hayToken = await ApiClient.hayTokenGuardado();
    if (!hayToken) {
      state = const AuthState(cargando: false, inicializando: false);
      return;
    }
    try {
      final usuario = await AuthService.me();
      state = AuthState(
        usuario: usuario,
        cargando: false,
        inicializando: false,
      );
    } catch (_) {
      await ApiClient.limpiarTokens();
      state = const AuthState(cargando: false, inicializando: false);
    }
  }

  Future<void> login(String credential, String password) async {
    state = state.copyWith(cargando: true, clearError: true);
    try {
      final usuario = await AuthService.login(
        credential: credential,
        password: password,
      );
      _limpiarCachesDeUsuario();
      state = AuthState(
        usuario: usuario,
        cargando: false,
        inicializando: false,
      );
    } catch (e) {
      state = AuthState(
        usuario: null,
        cargando: false,
        inicializando: false,
        error: _mensajeError(e),
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    await AuthService.logout();
    _limpiarCachesDeUsuario();
    state = const AuthState(
      usuario: null,
      cargando: false,
      inicializando: false,
    );
  }

  /// Invalida todos los providers que guardan datos del usuario logueado
  /// (perfil, hijos, mensualidades, materias, notas, etc). Sin esto, al
  /// cambiar de cuenta en la misma sesión de la app, Riverpod sigue
  /// mostrando los datos cacheados del usuario anterior hasta que algo
  /// los pise (ej. un pull-to-refresh) — eso es lo que causaba ver
  /// información del padre anterior después de loguearse con otro.
  void _limpiarCachesDeUsuario() {
    ref.invalidate(hijosProvider);
    ref.invalidate(mensualidadesProvider);
    ref.invalidate(estudiantePerfilProvider);
    ref.invalidate(docentePerfilProvider);
    ref.invalidate(misMateriasProvider);
    ref.invalidate(periodosEvaluacionProvider);
    ref.invalidate(periodoSeleccionadoProvider);
    ref.invalidate(boletinProvider);
    ref.invalidate(asistenciaResumenProvider);
    ref.invalidate(asistenciaDetalleProvider);
    ref.invalidate(horarioProvider);
    ref.invalidate(tareasProvider);
    ref.invalidate(qrFlowProvider);
    ref.invalidate(qrMultiFlowProvider);
    ref.invalidate(qrFamiliarFlowProvider);
    ref.invalidate(periodosEvaluacionHijoProvider);
    ref.invalidate(periodoSeleccionadoHijoProvider);
    ref.invalidate(boletinHijoProvider);
  }

  String _mensajeError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) return data['message'].toString();
      if (e.response?.statusCode == 401) return 'Usuario o contraseña incorrectos.';
      if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        return 'No se pudo conectar al servidor. Verificá tu conexión.';
      }
    }
    return 'No se pudo iniciar sesión. Intentá de nuevo.';
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);