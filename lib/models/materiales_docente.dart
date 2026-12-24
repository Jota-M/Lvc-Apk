// lib/models/materiales_docente.dart
import '../utils/date_utils.dart';

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

bool _toBool(dynamic v) {
  if (v == null) return false;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return false;
}

// ─────────────────────────────────────────────────────────────
// TIPO DE MATERIAL (PDF, Video, Presentación, Documento, etc.)
// ─────────────────────────────────────────────────────────────
class TipoMaterial {
  final int id;
  final String nombre;
  final String? icono;
  final String? color;
  final bool activo;
  final int orden;

  const TipoMaterial({
    required this.id,
    required this.nombre,
    this.icono,
    this.color,
    this.activo = true,
    this.orden = 0,
  });

  factory TipoMaterial.fromJson(Map<String, dynamic> json) => TipoMaterial(
    id: _toInt(json['id']),
    nombre: json['nombre']?.toString() ?? '',
    icono: json['icono']?.toString(),
    color: json['color']?.toString(),
    activo: _toBool(json['activo']),
    orden: _toInt(json['orden']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'icono': icono,
    'color': color,
    'activo': activo,
    'orden': orden,
  };
}

// ─────────────────────────────────────────────────────────────
// TEMA VINCULADO AL MATERIAL
// ─────────────────────────────────────────────────────────────
class TemaVinculadoDocente {
  final int temaId;
  final String? temaTitulo;
  final bool esPrincipal;
  final int orden;

  const TemaVinculadoDocente({
    required this.temaId,
    this.temaTitulo,
    this.esPrincipal = false,
    this.orden = 0,
  });

  factory TemaVinculadoDocente.fromJson(Map<String, dynamic> json) =>
      TemaVinculadoDocente(
        temaId: _toInt(json['tema_id'] ?? json['id']),
        temaTitulo:
            json['tema_titulo']?.toString() ?? json['titulo']?.toString(),
        esPrincipal: _toBool(json['es_principal']),
        orden: _toInt(json['orden']),
      );

  Map<String, dynamic> toJson() => {
    'tema_id': temaId,
    'es_principal': esPrincipal,
    'orden': orden,
  };
}

// ─────────────────────────────────────────────────────────────
// ITEM DE MATERIAL ACADÉMICO (VISTA DOCENTE)
// ─────────────────────────────────────────────────────────────
class MaterialDocenteItem {
  final int id;
  final String? codigoMaterial;
  final int asignacionDocenteId;
  final int tipoMaterialId;
  final String titulo;
  final String? descripcion;
  final bool esEnlaceExterno;
  final String? urlArchivo;
  final String? urlExterna;
  final String? nombreArchivo;
  final int? tamanoBytes;
  final String? tipoMime;
  final int? subidoPor;
  final bool visibleParaEstudiantes;
  final DateTime? fechaPublicacion;
  final DateTime? fechaDespublicacion;
  final bool requiereDescarga;
  final bool esDestacado;
  final int totalVistas;
  final int totalDescargas;
  final bool activo;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Campos adicionales procedentes de JOINs
  final String? tipoMaterialNombre;
  final String? tipoMaterialIcono;
  final String? tipoMaterialColor;
  final String? materiaNombre;
  final String? materiaCodigo;
  final String? gradoNombre;
  final int totalComentarios;
  final int totalFavoritos;
  final List<TemaVinculadoDocente> temas;

  const MaterialDocenteItem({
    required this.id,
    this.codigoMaterial,
    required this.asignacionDocenteId,
    required this.tipoMaterialId,
    required this.titulo,
    this.descripcion,
    required this.esEnlaceExterno,
    this.urlArchivo,
    this.urlExterna,
    this.nombreArchivo,
    this.tamanoBytes,
    this.tipoMime,
    this.subidoPor,
    required this.visibleParaEstudiantes,
    this.fechaPublicacion,
    this.fechaDespublicacion,
    required this.requiereDescarga,
    required this.esDestacado,
    required this.totalVistas,
    required this.totalDescargas,
    required this.activo,
    this.createdAt,
    this.updatedAt,
    this.tipoMaterialNombre,
    this.tipoMaterialIcono,
    this.tipoMaterialColor,
    this.materiaNombre,
    this.materiaCodigo,
    this.gradoNombre,
    this.totalComentarios = 0,
    this.totalFavoritos = 0,
    this.temas = const [],
  });

  /// URL lista para abrir o descargar
  String? get urlAbrir => esEnlaceExterno ? urlExterna : urlArchivo;

  /// Indica si el material se encuentra publicado actualmente
  bool get estaPublicado {
    if (fechaPublicacion == null) return false;
    final now = DateUtilsBolivia.now();
    if (fechaPublicacion!.isAfter(now)) return false;
    if (fechaDespublicacion != null && fechaDespublicacion!.isBefore(now)) {
      return false;
    }
    return true;
  }

  /// Tamaño formateado legible (KB, MB)
  String get tamanoLegible {
    if (tamanoBytes == null || tamanoBytes! <= 0) return '';
    if (tamanoBytes! < 1024 * 1024) {
      return '${(tamanoBytes! / 1024).toStringAsFixed(1)} KB';
    }
    return '${(tamanoBytes! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory MaterialDocenteItem.fromJson(Map<String, dynamic> json) {
    DateTime? parseDate(dynamic v) => DateUtilsBolivia.parseToBolivia(v);

    final rawTemas = json['temas'] as List? ?? [];

    return MaterialDocenteItem(
      id: _toInt(json['id']),
      codigoMaterial: json['codigo_material']?.toString(),
      asignacionDocenteId: _toInt(json['asignacion_docente_id']),
      tipoMaterialId: _toInt(json['tipo_material_id']),
      titulo: json['titulo']?.toString() ?? '',
      descripcion: json['descripcion']?.toString(),
      esEnlaceExterno: _toBool(json['es_enlace_externo']),
      urlArchivo: json['url_archivo']?.toString(),
      urlExterna: json['url_externa']?.toString(),
      nombreArchivo: json['nombre_archivo']?.toString(),
      tamanoBytes: json['tamano_bytes'] != null
          ? _toInt(json['tamano_bytes'])
          : null,
      tipoMime: json['tipo_mime']?.toString(),
      subidoPor: json['subido_por'] != null ? _toInt(json['subido_por']) : null,
      visibleParaEstudiantes: json['visible_para_estudiantes'] != null
          ? _toBool(json['visible_para_estudiantes'])
          : true,
      fechaPublicacion: parseDate(json['fecha_publicacion']),
      fechaDespublicacion: parseDate(json['fecha_despublicacion']),
      requiereDescarga: _toBool(json['requiere_descarga']),
      esDestacado: _toBool(json['es_destacado']),
      totalVistas: _toInt(json['total_vistas'] ?? json['contador_vistas']),
      totalDescargas: _toInt(
        json['total_descargas'] ?? json['contador_descargas'],
      ),
      activo: json['activo'] != null ? _toBool(json['activo']) : true,
      createdAt: parseDate(json['created_at']),
      updatedAt: parseDate(json['updated_at']),
      tipoMaterialNombre: json['tipo_material_nombre']?.toString(),
      tipoMaterialIcono: json['tipo_material_icono']?.toString(),
      tipoMaterialColor: json['tipo_material_color']?.toString(),
      materiaNombre: json['materia_nombre']?.toString(),
      materiaCodigo: json['materia_codigo']?.toString(),
      gradoNombre: json['grado_nombre']?.toString(),
      totalComentarios: _toInt(json['total_comentarios']),
      totalFavoritos: _toInt(json['total_favoritos']),
      temas: rawTemas
          .where((e) => e != null)
          .map((e) => TemaVinculadoDocente.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// RESPUESTA PAGINADA DE MATERIALES
// ─────────────────────────────────────────────────────────────
class PaginacionMateriales {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const PaginacionMateriales({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PaginacionMateriales.fromJson(Map<String, dynamic> json) =>
      PaginacionMateriales(
        total: _toInt(json['total']),
        page: _toInt(json['page']),
        limit: _toInt(json['limit']),
        totalPages: _toInt(json['total_pages']),
      );
}

class MaterialesPaginadosResponse {
  final List<MaterialDocenteItem> materiales;
  final PaginacionMateriales paginacion;

  const MaterialesPaginadosResponse({
    required this.materiales,
    required this.paginacion,
  });

  factory MaterialesPaginadosResponse.fromJson(Map<String, dynamic> json) {
    final rawLista = json['materiales'] as List? ?? [];
    return MaterialesPaginadosResponse(
      materiales: rawLista
          .map((e) => MaterialDocenteItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      paginacion: PaginacionMateriales.fromJson(
        json['paginacion'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// COMENTARIO / DUDA ACADÉMICA
// ─────────────────────────────────────────────────────────────
class ComentarioMaterial {
  final int id;
  final int materialAcademicoId;
  final int usuarioId;
  final String contenido;
  final int? comentarioPadreId;
  final bool esDuda;
  final bool resuelto;
  final DateTime? createdAt;
  final String? usuarioNombre;
  final String? usuarioRol;
  final List<ComentarioMaterial> respuestas;

  const ComentarioMaterial({
    required this.id,
    required this.materialAcademicoId,
    required this.usuarioId,
    required this.contenido,
    this.comentarioPadreId,
    required this.esDuda,
    required this.resuelto,
    this.createdAt,
    this.usuarioNombre,
    this.usuarioRol,
    this.respuestas = const [],
  });

  factory ComentarioMaterial.fromJson(Map<String, dynamic> json) {
    final rawRespuestas = json['respuestas'] as List? ?? [];
    return ComentarioMaterial(
      id: _toInt(json['id']),
      materialAcademicoId: _toInt(json['material_academico_id']),
      usuarioId: _toInt(json['usuario_id']),
      contenido: json['contenido']?.toString() ?? '',
      comentarioPadreId: json['comentario_padre_id'] != null
          ? _toInt(json['comentario_padre_id'])
          : null,
      esDuda: _toBool(json['es_duda']),
      resuelto: _toBool(json['resuelto']),
      createdAt: DateUtilsBolivia.parseToBolivia(json['created_at']),
      usuarioNombre:
          json['usuario_nombre']?.toString() ??
          json['nombre_completo']?.toString() ??
          json['username']?.toString(),
      usuarioRol:
          json['usuario_rol']?.toString() ?? json['rol_nombre']?.toString(),
      respuestas: rawRespuestas
          .where((e) => e != null)
          .map((e) => ComentarioMaterial.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// ESTADÍSTICAS DEL MATERIAL
// ─────────────────────────────────────────────────────────────
class EstadisticasMaterial {
  final int totalVistas;
  final int totalDescargas;
  final int estudiantesUnicos;
  final double duracionPromedioSegundos;

  const EstadisticasMaterial({
    this.totalVistas = 0,
    this.totalDescargas = 0,
    this.estudiantesUnicos = 0,
    this.duracionPromedioSegundos = 0,
  });

  factory EstadisticasMaterial.fromJson(Map<String, dynamic> json) =>
      EstadisticasMaterial(
        totalVistas: _toInt(json['total_vistas'] ?? json['total_accesos']),
        totalDescargas: _toInt(json['total_descargas']),
        estudiantesUnicos: _toInt(
          json['estudiantes_unicos'] ?? json['usuarios_unicos'],
        ),
        duracionPromedioSegundos:
            (json['duracion_promedio_segundos'] as num?)?.toDouble() ?? 0,
      );
}

// ─────────────────────────────────────────────────────────────
// PARÁMETROS PARA CREAR O EDITAR MATERIAL
// ─────────────────────────────────────────────────────────────
class CrearMaterialParams {
  final int asignacionDocenteId;
  final int tipoMaterialId;
  final String titulo;
  final String? descripcion;
  final bool esEnlaceExterno;
  final String? urlExterna;
  final String? archivoPath;
  final String? nombreArchivo;
  final bool visibleParaEstudiantes;
  final bool esDestacado;
  final bool requiereDescarga;
  final DateTime? fechaPublicacion;
  final List<int> temasIds;

  const CrearMaterialParams({
    required this.asignacionDocenteId,
    required this.tipoMaterialId,
    required this.titulo,
    this.descripcion,
    required this.esEnlaceExterno,
    this.urlExterna,
    this.archivoPath,
    this.nombreArchivo,
    this.visibleParaEstudiantes = true,
    this.esDestacado = false,
    this.requiereDescarga = false,
    this.fechaPublicacion,
    this.temasIds = const [],
  });
}
