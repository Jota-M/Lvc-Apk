double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

// ─────────────────────────────────────────────────────────────
// TEMARIO — unidades con sus temas y progreso
// ─────────────────────────────────────────────────────────────

class TemarioTema {
  final int temaId;
  final int numeroTema;
  final String temaTitulo;
  final String? temaDescripcion;
  final String? nivelDificultad;
  final int? duracionEstimada;
  final bool esObligatorio;
  final int materialesDisponibles;
  final String estadoProgreso; // no_iniciado | en_progreso | completado | revisando
  final double porcentajeAvance;

  TemarioTema({
    required this.temaId,
    required this.numeroTema,
    required this.temaTitulo,
    this.temaDescripcion,
    this.nivelDificultad,
    this.duracionEstimada,
    required this.esObligatorio,
    required this.materialesDisponibles,
    required this.estadoProgreso,
    required this.porcentajeAvance,
  });

  factory TemarioTema.fromJson(Map<String, dynamic> json) => TemarioTema(
    temaId: json['tema_id'],
    numeroTema: _toInt(json['numero_tema']),
    temaTitulo: json['tema_titulo'] ?? '',
    temaDescripcion: json['tema_descripcion'],
    nivelDificultad: json['nivel_dificultad'],
    duracionEstimada: json['duracion_estimada'] == null ? null : _toInt(json['duracion_estimada']),
    esObligatorio: json['es_obligatorio'] ?? true,
    materialesDisponibles: _toInt(json['materiales_disponibles']),
    estadoProgreso: json['estado_progreso'] ?? 'no_iniciado',
    porcentajeAvance: _toDouble(json['porcentaje_avance']) ?? 0,
  );
}

class TemarioUnidad {
  final int unidadId;
  final int numeroUnidad;
  final String unidadTitulo;
  final String? unidadDescripcion;
  final List<TemarioTema> temas;

  TemarioUnidad({
    required this.unidadId,
    required this.numeroUnidad,
    required this.unidadTitulo,
    this.unidadDescripcion,
    required this.temas,
  });

  int get totalTemas => temas.length;
  int get temasCompletados => temas.where((t) => t.estadoProgreso == 'completado').length;

  /// El endpoint devuelve filas planas (unidad × tema, con LEFT JOIN),
  /// así que hay que agruparlas en el cliente. Una unidad sin temas
  /// activos llega con tema_id = null.
  static List<TemarioUnidad> agruparDesdeFilas(List<dynamic> filas) {
    final Map<int, TemarioUnidad> porUnidad = {};
    final List<int> orden = [];

    for (final fila in filas) {
      final row = fila as Map<String, dynamic>;
      final unidadId = row['unidad_id'];
      if (!porUnidad.containsKey(unidadId)) {
        porUnidad[unidadId] = TemarioUnidad(
          unidadId: unidadId,
          numeroUnidad: _toInt(row['numero_unidad']),
          unidadTitulo: row['unidad_titulo'] ?? '',
          unidadDescripcion: row['unidad_descripcion'],
          temas: [],
        );
        orden.add(unidadId);
      }
      if (row['tema_id'] != null) {
        porUnidad[unidadId]!.temas.add(TemarioTema.fromJson(row));
      }
    }

    return orden.map((id) => porUnidad[id]!).toList();
  }
}

// ─────────────────────────────────────────────────────────────
// MATERIALES
// ─────────────────────────────────────────────────────────────

class TemaVinculado {
  final int? temaId;
  final String? temaTitulo;
  final bool esPrincipal;

  TemaVinculado({this.temaId, this.temaTitulo, required this.esPrincipal});

  factory TemaVinculado.fromJson(Map<String, dynamic> json) => TemaVinculado(
    temaId: json['tema_id'],
    temaTitulo: json['tema_titulo'],
    esPrincipal: json['es_principal'] ?? false,
  );
}

class MaterialItem {
  final int id;
  final String? codigoMaterial;
  final String titulo;
  final String? descripcion;
  final bool esEnlaceExterno;
  final String? urlArchivo;
  final String? urlExterna;
  final String? nombreArchivo;
  final int? tamanoBytes;
  final String? tipoMime;
  final bool requiereDescarga;
  final bool esDestacado;
  final int contadorVistas;
  final int contadorDescargas;
  final String? fechaPublicacion;
  final String? tipoMaterialNombre;
  final String? tipoMaterialIcono;
  final String? tipoMaterialColor;
  final bool esFavorito;
  final bool yaAccedido;
  final int totalComentarios;
  final List<TemaVinculado> temas;

  MaterialItem({
    required this.id,
    this.codigoMaterial,
    required this.titulo,
    this.descripcion,
    required this.esEnlaceExterno,
    this.urlArchivo,
    this.urlExterna,
    this.nombreArchivo,
    this.tamanoBytes,
    this.tipoMime,
    required this.requiereDescarga,
    required this.esDestacado,
    required this.contadorVistas,
    required this.contadorDescargas,
    this.fechaPublicacion,
    this.tipoMaterialNombre,
    this.tipoMaterialIcono,
    this.tipoMaterialColor,
    required this.esFavorito,
    required this.yaAccedido,
    required this.totalComentarios,
    required this.temas,
  });

  /// URL para abrir/descargar, sea archivo propio o enlace externo.
  String? get urlAbrir => esEnlaceExterno ? urlExterna : urlArchivo;

  factory MaterialItem.fromJson(Map<String, dynamic> json) => MaterialItem(
    id: json['id'],
    codigoMaterial: json['codigo_material'],
    titulo: json['titulo'] ?? '',
    descripcion: json['descripcion'],
    esEnlaceExterno: json['es_enlace_externo'] ?? false,
    urlArchivo: json['url_archivo'],
    urlExterna: json['url_externa'],
    nombreArchivo: json['nombre_archivo'],
    tamanoBytes: json['tamano_bytes'] == null ? null : _toInt(json['tamano_bytes']),
    tipoMime: json['tipo_mime'],
    requiereDescarga: json['requiere_descarga'] ?? false,
    esDestacado: json['es_destacado'] ?? false,
    contadorVistas: _toInt(json['contador_vistas']),
    contadorDescargas: _toInt(json['contador_descargas']),
    fechaPublicacion: json['fecha_publicacion'],
    tipoMaterialNombre: json['tipo_material_nombre'],
    tipoMaterialIcono: json['tipo_material_icono'],
    tipoMaterialColor: json['tipo_material_color'],
    esFavorito: json['es_favorito'] ?? false,
    yaAccedido: json['ya_accedido'] ?? false,
    totalComentarios: _toInt(json['total_comentarios']),
    temas: (json['temas'] as List? ?? [])
        .where((e) => e != null)
        .map((e) => TemaVinculado.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}