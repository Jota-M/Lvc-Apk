import 'api_client.dart';
import '../models/docente_perfil.dart';

class DocenteService {
  static Future<DocentePerfil> miPerfil() async {
    final response = await ApiClient.instance.get('/docentes/mi-perfil');
    return DocentePerfil.fromJson(response.data['data']['docente']);
  }
}