import 'dart:async';
import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';
import '../services/push_service.dart';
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
import 'alertas_badge_provider.dart';
import 'notificacion_provider.dart';
import 'seguimiento_provider.dart';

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
      unawaited(PushService.registrar());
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
      unawaited(PushService.registrar());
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

  void limpiarError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<void> logout() async {
    await PushService.quitar();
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
    ref.invalidate(libretaHijoProvider);
    ref.invalidate(boletinHijoProvider);
    ref.invalidate(calificacionesDetalleHijoProvider);
    ref.invalidate(inicialDetalleHijoProvider);
    ref.invalidate(alertasBadgeProvider);
    ref.invalidate(bandejaProvider);
    ref.invalidate(seguimientoBadgeHomeProvider);
  }

  String _mensajeError(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return 'El servidor tardó demasiado en responder. Verificá tu conexión e intentá de nuevo.';
      }
      if (e.type == DioExceptionType.connectionError) {
        return 'No se pudo conectar al servidor. Verificá tu conexión a internet.';
      }

      String? backendMessage;
      final data = e.response?.data;
      if (data is Map) {
        final rawMsg = data['message'] ?? data['error'];
        if (rawMsg is List) {
          final joined = rawMsg
              .map((item) => item?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .join(' ');
          if (joined.isNotEmpty) backendMessage = joined;
        } else if (rawMsg != null) {
          final trimmed = rawMsg.toString().trim();
          if (trimmed.isNotEmpty) backendMessage = trimmed;
        }
      }

      if (backendMessage != null) {
        final lower = backendMessage.toLowerCase();
        if (lower.contains('invalid credential') ||
            lower.contains('wrong password') ||
            lower.contains('incorrect password') ||
            lower.contains('invalid password') ||
            lower.contains('invalid email') ||
            lower.contains('user not found') ||
            lower.contains('unauthorized') ||
            lower.contains('credenciales inválidas') ||
            lower.contains('credenciales incorrectas')) {
          return 'Usuario o contraseña incorrectos. Verificá tus datos e intentá de nuevo.';
        }
        if (lower.contains('inactive') ||
            lower.contains('disabled') ||
            lower.contains('suspended') ||
            lower.contains('locked') ||
            lower.contains('blocked')) {
          return 'Tu cuenta está desactivada o bloqueada. Contactá con administración.';
        }
        return backendMessage;
      }

      final statusCode = e.response?.statusCode;
      if (statusCode == 400 || statusCode == 422) {
        return 'Los datos ingresados no son válidos. Revisá tu usuario y contraseña.';
      }
      if (statusCode == 401) {
        return 'Usuario o contraseña incorrectos. Verificá tus datos e intentá de nuevo.';
      }
      if (statusCode == 403) {
        return 'No tenés permiso para acceder con esta cuenta. Contactá con administración.';
      }
      if (statusCode == 404) {
        return 'No encontramos una cuenta con esos datos.';
      }
      if (statusCode == 429) {
        return 'Demasiados intentos fallidos. Esperá unos minutos e intentá nuevamente.';
      }
      if (statusCode != null && statusCode >= 500) {
        return 'El servidor está teniendo problemas en este momento. Intentá más tarde.';
      }
    }
    return 'No se pudo iniciar sesión. Intentá de nuevo.';
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);