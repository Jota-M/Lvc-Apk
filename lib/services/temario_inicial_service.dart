// services/temario_inicial_service.dart
import 'api_client.dart';
import '../models/temario_inicial_docente.dart';

class TemarioInicialService {
  /// GET /inicial/actividades
  static Future<List<ActividadInicial>> getActividades({
    int? gradoMateriaId,
    int? gradoId,
    String? campoCodigo,
  }) async {
    final queryParams = <String, dynamic>{};
    if (gradoMateriaId != null) queryParams['gradoMateriaId'] = gradoMateriaId;
    if (gradoId != null) queryParams['gradoId'] = gradoId;
    if (campoCodigo != null && campoCodigo.isNotEmpty) {
      queryParams['campoCodigo'] = campoCodigo;
    }

    final response = await ApiClient.instance.get(
      '/inicial/actividades',
      queryParameters: queryParams,
    );

    final data = response.data['data'] as List?;
    if (data == null) return [];
    return data
        .map((e) => ActividadInicial.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /inicial/actividades
  static Future<ActividadInicial> crearActividad({
    required int gradoMateriaId,
    required String campoCodigo,
    required String tipo,
    required String titulo,
    String? descripcion,
    String? url,
    String? emoji,
    String? colorFondo,
    Map<String, dynamic>? contenidoInteractivo,
  }) async {
    final body = <String, dynamic>{
      'grado_materia_id': gradoMateriaId,
      'campo_codigo': campoCodigo,
      'tipo': tipo,
      'titulo': titulo.trim(),
      if (descripcion != null && descripcion.trim().isNotEmpty)
        'descripcion': descripcion.trim(),
      if (url != null && url.trim().isNotEmpty) 'url': url.trim(),
      if (emoji != null && emoji.trim().isNotEmpty) 'emoji': emoji.trim(),
      if (colorFondo != null && colorFondo.trim().isNotEmpty)
        'color_fondo': colorFondo.trim(),
      'contenido_interactivo': ?contenidoInteractivo,
    };

    final response = await ApiClient.instance.post(
      '/inicial/actividades',
      data: body,
    );

    return ActividadInicial.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// PUT /inicial/actividades/:id
  static Future<ActividadInicial> actualizarActividad(
    int id, {
    String? tipo,
    String? titulo,
    String? descripcion,
    String? url,
    String? emoji,
    String? colorFondo,
    Map<String, dynamic>? contenidoInteractivo,
  }) async {
    final body = <String, dynamic>{
      'tipo': ?tipo,
      if (titulo != null) 'titulo': titulo.trim(),
      if (descripcion != null) 'descripcion': descripcion.trim(),
      if (url != null) 'url': url.trim(),
      if (emoji != null) 'emoji': emoji.trim(),
      if (colorFondo != null) 'color_fondo': colorFondo.trim(),
      'contenido_interactivo': ?contenidoInteractivo,
    };

    final response = await ApiClient.instance.put(
      '/inicial/actividades/$id',
      data: body,
    );

    return ActividadInicial.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  /// DELETE /inicial/actividades/:id
  static Future<void> eliminarActividad(int id) async {
    await ApiClient.instance.delete('/inicial/actividades/$id');
  }

  /// POST /inicial/actividades/generar-ia
  static Future<List<PropuestaActividadIA>> generarActividadesIA({
    required String campoCodigo,
    required String campoNombre,
    required String tema,
    String? gradoNombre,
    String formato = 'juego',
    String tipoJuego = 'mixto',
    int cantidad = 3,
  }) async {
    final body = <String, dynamic>{
      'campoCodigo': campoCodigo,
      'campoNombre': campoNombre,
      'tema': tema.trim(),
      'gradoNombre': ?gradoNombre,
      'formato': formato,
      'tipoJuego': tipoJuego,
      'cantidad': cantidad,
    };

    final response = await ApiClient.instance.post(
      '/inicial/actividades/generar-ia',
      data: body,
    );

    final lista = response.data['data'] as List?;
    if (lista == null) return [];
    return lista
        .map((e) => PropuestaActividadIA.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
