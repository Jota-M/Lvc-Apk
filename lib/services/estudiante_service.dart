import 'api_client.dart';
import '../models/estudiante_perfil.dart';

class EstudianteService {
  static Future<EstudiantePerfil> perfil() async {
    final response = await ApiClient.instance.get('/estudianted/perfil');
    return EstudiantePerfil.fromJson(response.data['data']['perfil']);
  }

// Pendiente: misMaterias(), boletin(), asistencia(), horario(), tareas() —
// el backend ya los tiene listos en /estudianted/, se van sumando a
// medida que armamos cada pantalla.
}