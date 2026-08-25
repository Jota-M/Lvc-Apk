import 'api_client.dart';
import '../models/galeria.dart';

/// Carrusel de fotos institucionales del home. Un solo endpoint público
/// (cualquier rol logueado, sin permiso especial) — la gestión (subir,
/// editar, borrar) es cosa del panel de admin/secretaría en la web, la
/// app solo lee.
class GaleriaService {
  /// GET /galeria/vigentes
  static Future<List<FotoGaleria>> vigentes() async {
    final response = await ApiClient.instance.get('/galeria/vigentes');
    final fotos = response.data['data']['fotos'] as List;
    return fotos.map((e) => FotoGaleria.fromJson(e as Map<String, dynamic>)).toList();
  }
}