import 'dart:async';
import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'api_client.dart';

/// Servicio de notificaciones push (Firebase Cloud Messaging).
/// Todos los métodos son seguros si Firebase no está inicializado
/// (p. ej. en tests o en plataformas no móviles).
class PushService {
  PushService._();

  static StreamSubscription<String>? _tokenRefreshSub;
  static StreamSubscription<RemoteMessage>? _onMessageSub;
  static StreamSubscription<RemoteMessage>? _onMessageOpenedSub;

  static bool get _disponible => Firebase.apps.isNotEmpty;

  static Future<void> _enviarTokenAlBackend(String token) async {
    await ApiClient.instance.post(
      '/dispositivos',
      data: {'token': token},
    );
  }

  /// Pide permiso de notificaciones, obtiene el token FCM y lo registra
  /// en el backend. Escucha `onTokenRefresh` una sola vez.
  static Future<void> registrar() async {
    if (!_disponible) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _enviarTokenAlBackend(token);
      }

      _tokenRefreshSub ??= messaging.onTokenRefresh.listen((nuevoToken) async {
        if (nuevoToken.isEmpty) return;
        try {
          if (!await ApiClient.hayTokenGuardado()) return;
          await _enviarTokenAlBackend(nuevoToken);
        } catch (e) {
          debugPrint('PushService onTokenRefresh error: $e');
        }
      });
    } catch (e) {
      debugPrint('PushService.registrar error: $e');
    }
  }

  /// Elimina el registro del token FCM en el backend y en el dispositivo.
  /// Nunca lanza excepciones ni bloquea el logout si falla la red.
  static Future<void> quitar() async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;

    if (!_disponible) return;

    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiClient.instance.delete(
          '/dispositivos',
          data: {'token': token},
          options: Options(
            sendTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('PushService.quitar DELETE error: $e');
    }

    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('PushService.quitar deleteToken error: $e');
    }
  }

  /// Extrae `notificacion_id` del payload `data` de FCM como entero.
  static int? extraerNotificacionId(RemoteMessage message) {
    final raw = message.data['notificacion_id'];
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  /// Configura los listeners de mensajes en primer plano y apertura al tocar.
  static void configurarListeners({
    required VoidCallback onMensajeEnPrimerPlano,
    required void Function(int notificacionId) onAbrirNotificacion,
  }) {
    if (!_disponible) return;

    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();

    _onMessageSub = FirebaseMessaging.onMessage.listen((_) {
      onMensajeEnPrimerPlano();
    });

    _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      final id = extraerNotificacionId(msg);
      if (id != null) onAbrirNotificacion(id);
    });
  }

  /// Devuelve el `notificacion_id` si la app se abrió tocando una notificación
  /// estando completamente cerrada.
  static Future<int?> obtenerNotificacionInicial() async {
    if (!_disponible) return null;
    try {
      final msg = await FirebaseMessaging.instance.getInitialMessage();
      return msg != null ? extraerNotificacionId(msg) : null;
    } catch (e) {
      debugPrint('PushService.obtenerNotificacionInicial error: $e');
      return null;
    }
  }

  static Future<void> cancelarListeners() async {
    await _onMessageSub?.cancel();
    _onMessageSub = null;
    await _onMessageOpenedSub?.cancel();
    _onMessageOpenedSub = null;
  }
}
