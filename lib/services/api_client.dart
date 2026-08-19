import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config/app_config.dart';

const _storage = FlutterSecureStorage();
const _accessTokenKey = 'access_token';
const _refreshTokenKey = 'refresh_token';

class ApiClient {
  ApiClient._();

  // TODO: confirmá que esta es tu URL real de producción (Render).
  static const String baseUrl = AppConfig.apiBaseUrl;

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  )..interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: _accessTokenKey);
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        // 401 => intentamos refrescar el token una vez
        if (error.response?.statusCode == 401) {
          final refreshed = await _tryRefresh();
          if (refreshed) {
            final token = await _storage.read(key: _accessTokenKey);
            final req = error.requestOptions;
            req.headers['Authorization'] = 'Bearer $token';
            try {
              final response = await _dio.fetch(req);
              return handler.resolve(response);
            } catch (_) {
              // sigue al error original si el reintento también falla
            }
          }
        }
        handler.next(error);
      },
    ),
  );

  static Dio get instance => _dio;

  // Dio "limpio", sin el interceptor de Authorization, exclusivo para el
  // refresh. Si usáramos _dio acá, el interceptor onRequest pisaría el
  // header con el access token (expirado) en vez del refresh token.
  static final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  static Future<bool> _tryRefresh() async {
    final refreshToken = await _storage.read(key: _refreshTokenKey);
    if (refreshToken == null) return false;
    try {
      final response = await _refreshDio.post(
        '/auth/refresh-token',
        options: Options(headers: {'Authorization': 'Bearer $refreshToken'}),
      );
      final newToken = response.data['data']?['accessToken'];
      if (newToken == null) return false;
      await _storage.write(key: _accessTokenKey, value: newToken);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> guardarTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
  }

  static Future<void> limpiarTokens() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }

  static Future<bool> hayTokenGuardado() async {
    final token = await _storage.read(key: _accessTokenKey);
    return token != null;
  }
}