int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// Contenido completo de un tema — incluye el markdown generado por el
/// docente (con ayuda de IA), no solo la metadata resumida del temario.
/// GET /materiales/temas/:id
class TemaContenido {
  final int id;
  final int numeroTema;
  final String titulo;
  final String? descripcion;
  final String? contenido; // markdown
  final String? nivelDificultad;
  final int? duracionEstimada;
  final String unidadTitulo;
  final int numeroUnidad;
  final int totalMateriales;

  TemaContenido({
    required this.id,
    required this.numeroTema,
    required this.titulo,
    this.descripcion,
    this.contenido,
    this.nivelDificultad,
    this.duracionEstimada,
    required this.unidadTitulo,
    required this.numeroUnidad,
    required this.totalMateriales,
  });

  factory TemaContenido.fromJson(Map<String, dynamic> json) => TemaContenido(
    id: json['id'],
    numeroTema: _toInt(json['numero_tema']),
    titulo: json['titulo'] ?? '',
    descripcion: json['descripcion'],
    contenido: json['contenido'],
    nivelDificultad: json['nivel_dificultad'],
    duracionEstimada: json['duracion_estimada'] == null ? null : _toInt(json['duracion_estimada']),
    unidadTitulo: json['unidad_titulo'] ?? '',
    numeroUnidad: _toInt(json['numero_unidad']),
    totalMateriales: _toInt(json['total_materiales']),
  );
}