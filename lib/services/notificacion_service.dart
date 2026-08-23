import 'api_client.dart';
import '../models/notificacion_bandeja.dart';

/// Bandeja interna (🔔) — avisos institucionales que crea secretaría/admin
/// (aviso_general, pago_vencido, comunicado_grado, individual). Mismas
/// rutas que usa NotificacionCampana.tsx en la web: /api/notificaciones/*.
/// No confundir con AlertaRendimientoService, que son las alertas de
/// riesgo académico generadas por el ML.
class NotificacionService {
  /// GET /notificaciones/mis-notificaciones
  static Future<BandejaPagina> misNotificaciones({
    bool soloNoLeidas = false,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await ApiClient.instance.get(
      '/notificaciones/mis-notificaciones',
      queryParameters: {
        'solo_no_leidas': soloNoLeidas,
        'page': page,
        'limit': limit,
      },
    );
    return BandejaPagina.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  /// GET /notificaciones/badge — solo el contador, liviano para polling.
  static Future<int> badge() async {
    final response = await ApiClient.instance.get('/notificaciones/badge');
    return response.data['data']['no_leidas'] as int? ?? 0;
  }

  /// GET /notificaciones/mis-notificaciones/:id — detalle completo (foto,
  /// adjunto) para la pantalla de detalle.
  static Future<NotificacionDetalle> obtenerDetalle(int notificacionId) async {
    final response = await ApiClient.instance.get('/notificaciones/mis-notificaciones/$notificacionId');
    return NotificacionDetalle.fromJson(response.data['data']['notificacion'] as Map<String, dynamic>);
  }

  /// PATCH /notificaciones/:id/leer
  static Future<void> marcarLeido(int notificacionId) async {
    await ApiClient.instance.patch('/notificaciones/$notificacionId/leer');
  }

  /// PATCH /notificaciones/leer-todas
  static Future<void> marcarTodasLeidas() async {
    await ApiClient.instance.patch('/notificaciones/leer-todas');
  }
}