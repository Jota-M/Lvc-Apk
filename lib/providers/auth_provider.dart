import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/usuario.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';

class AuthState {
  final Usuario? usuario;
  final bool cargando;
  final String? error;

  const AuthState({this.usuario, this.cargando = false, this.error});

  bool get autenticado => usuario != null;

  AuthState copyWith({
    Usuario? usuario,
    bool? cargando,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      usuario: usuario ?? this.usuario,
      cargando: cargando ?? this.cargando,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restaurarSesion();
    return const AuthState(cargando: true);
  }

  Future<void> _restaurarSesion() async {
    final hayToken = await ApiClient.hayTokenGuardado();
    if (!hayToken) {
      state = const AuthState(cargando: false);
      return;
    }
    try {
      final usuario = await AuthService.me();
      state = AuthState(usuario: usuario, cargando: false);
    } catch (_) {
      await ApiClient.limpiarTokens();
      state = const AuthState(cargando: false);
    }
  }

  Future<void> login(String credential, String password) async {
    state = state.copyWith(cargando: true, clearError: true);
    try {
      final usuario = await AuthService.login(
        credential: credential,
        password: password,
      );
      state = AuthState(usuario: usuario, cargando: false);
    } catch (e) {
      state = AuthState(usuario: null, cargando: false, error: _mensajeError(e));
      rethrow;
    }
  }

  Future<void> logout() async {
    await AuthService.logout();
    state = const AuthState(usuario: null, cargando: false);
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