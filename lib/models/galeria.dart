int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? def;
  return def;
}

/// Una foto del carrusel institucional — GET /galeria/vigentes.
/// El backend ya filtra por activo + rango de fechas, así que acá solo
/// llega lo que corresponde mostrar hoy, en el orden correcto.
class FotoGaleria {
  final int id;
  final String titulo;
  final String imagenUrl;
  final int orden;

  FotoGaleria({
    required this.id,
    required this.titulo,
    required this.imagenUrl,
    required this.orden,
  });

  factory FotoGaleria.fromJson(Map<String, dynamic> json) => FotoGaleria(
    id: _int(json['id']),
    titulo: json['titulo'] ?? '',
    imagenUrl: json['imagen_url'] ?? '',
    orden: _int(json['orden']),
  );
}