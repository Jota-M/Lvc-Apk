import 'api_client.dart';
import '../models/configuracion.dart';

/// Todo lo de "Mi cuenta" — funciona igual para cualquier rol logueado,
/// el backend solo mira req.user.id (mismas rutas /api/configuracion/*
/// que usa el panel web, sin permiso especial de por medio).
class ConfiguracionService {
  /// GET /configuracion/perfil
  static Future<Perfil> obtenerPerfil() async {
    final response = await ApiClient.instance.get('/configuracion/perfil');
    return Perfil.fromJson(response.data['data']['perfil'] as Map<String, dynamic>);
  }

  /// PUT /configuracion/perfil — hoy el backend solo admite cambiar el email.
  static Future<void> actualizarEmail(String email) async {
    await ApiClient.instance.put('/configuracion/perfil', data: {'email': email});
  }

  /// PUT /configuracion/cambiar-password
  /// Puede tirar DioException 400 (no coinciden / muy corta) o 401
  /// (contraseña actual incorrecta) — se muestran tal cual vienen del
  /// backend, mismos mensajes que en la web.
  static Future<void> cambiarPassword({
    required String actual,
    required String nueva,
    required String confirmacion,
  }) async {
    await ApiClient.instance.put('/configuracion/cambiar-password', data: {
      'password_actual': actual,
      'password_nueva': nueva,
      'password_confirmacion': confirmacion,
    });
  }

  /// GET /configuracion/sesiones
  static Future<List<Sesion>> obtenerSesiones() async {
    final response = await ApiClient.instance.get('/configuracion/sesiones');
    final sesiones = response.data['data']['sesiones'] as List;
    return sesiones.map((e) => Sesion.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// DELETE /configuracion/sesiones/:id
  static Future<void> cerrarSesion(int sesionId) async {
    await ApiClient.instance.delete('/configuracion/sesiones/$sesionId');
  }

  /// DELETE /configuracion/sesiones — todas menos la actual.
  static Future<int> cerrarTodasLasSesiones() async {
    final response = await ApiClient.instance.delete('/configuracion/sesiones');
    return response.data['data']['sesiones_cerradas'] as int? ?? 0;
  }

  /// GET /configuracion/actividad
  static Future<ActividadPagina> obtenerActividad({int limit = 20, int offset = 0}) async {
    final response = await ApiClient.instance.get(
      '/configuracion/actividad',
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return ActividadPagina.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}