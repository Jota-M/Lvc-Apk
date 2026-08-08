import 'api_client.dart';
import '../models/usuario.dart';

class AuthService {
  static Future<Usuario> login({
    required String credential,
    required String password,
  }) async {
    final response = await ApiClient.instance.post(
      '/auth/login',
      data: {'credential': credential, 'password': password},
    );

    final data = response.data['data'];

    // Estos campos (accessToken/refreshToken) todavía no existen en el
    // backend actual — hay que agregarlos en authController.login (Opción B).
    final accessToken = data['accessToken'];
    final refreshToken = data['refreshToken'];

    if (accessToken != null && refreshToken != null) {
      await ApiClient.guardarTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    }

    return Usuario.fromJson(data['user']);
  }

  static Future<void> logout() async {
    try {
      await ApiClient.instance.post('/auth/logout');
    } finally {
      await ApiClient.limpiarTokens();
    }
  }

  static Future<Usuario> me() async {
    final response = await ApiClient.instance.get('/auth/me');
    return Usuario.fromJson(response.data['data']['user']);
  }
}