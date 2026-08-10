/// Un material marcado como favorito. Viene de favorito_material + join
/// con material_academico y tipo_material (ver FavoritoMaterial.findByMatricula).
class FavoritoItem {
  final int id;
  final int materialAcademicoId;
  final String? notasPersonales;
  final String materialTitulo;
  final String? materialDescripcion;
  final String? urlArchivo;
  final String? urlExterna;
  final bool esEnlaceExterno;
  final String? tipoMaterialNombre;
  final String? tipoMaterialIcono;
  final String? tipoMaterialColor;

  FavoritoItem({
    required this.id,
    required this.materialAcademicoId,
    this.notasPersonales,
    required this.materialTitulo,
    this.materialDescripcion,
    this.urlArchivo,
    this.urlExterna,
    required this.esEnlaceExterno,
    this.tipoMaterialNombre,
    this.tipoMaterialIcono,
    this.tipoMaterialColor,
  });

  String? get urlAbrir => esEnlaceExterno ? urlExterna : urlArchivo;

  factory FavoritoItem.fromJson(Map<String, dynamic> json) => FavoritoItem(
    id: json['id'],
    materialAcademicoId: json['material_academico_id'],
    notasPersonales: json['notas_personales'],
    materialTitulo: json['material_titulo'] ?? '',
    materialDescripcion: json['material_descripcion'],
    urlArchivo: json['url_archivo'],
    urlExterna: json['url_externa'],
    esEnlaceExterno: json['es_enlace_externo'] ?? false,
    tipoMaterialNombre: json['tipo_material_nombre'],
    tipoMaterialIcono: json['tipo_material_icono'],
    tipoMaterialColor: json['tipo_material_color'],
  );
}