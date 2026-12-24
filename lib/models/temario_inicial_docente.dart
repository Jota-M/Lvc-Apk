// models/temario_inicial_docente.dart
import 'package:flutter/material.dart';

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

enum TipoActividadInicial {
  juego,
  video,
  imagen,
  actividad,
}

extension TipoActividadInicialX on TipoActividadInicial {
  String get valor {
    switch (this) {
      case TipoActividadInicial.juego:
        return 'juego';
      case TipoActividadInicial.video:
        return 'video';
      case TipoActividadInicial.imagen:
        return 'imagen';
      case TipoActividadInicial.actividad:
        return 'actividad';
    }
  }

  String get label {
    switch (this) {
      case TipoActividadInicial.juego:
        return 'Minijuego Interactivo';
      case TipoActividadInicial.video:
        return 'Video Educativo';
      case TipoActividadInicial.imagen:
        return 'Lámina / Imagen';
      case TipoActividadInicial.actividad:
        return 'Actividad Lúdica';
    }
  }

  IconData get icon {
    switch (this) {
      case TipoActividadInicial.juego:
        return Icons.sports_esports_rounded;
      case TipoActividadInicial.video:
        return Icons.play_circle_rounded;
      case TipoActividadInicial.imagen:
        return Icons.image_rounded;
      case TipoActividadInicial.actividad:
        return Icons.auto_stories_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TipoActividadInicial.juego:
        return const Color(0xFF10B981);
      case TipoActividadInicial.video:
        return const Color(0xFFEF4444);
      case TipoActividadInicial.imagen:
        return const Color(0xFF8B5CF6);
      case TipoActividadInicial.actividad:
        return const Color(0xFFF59E0B);
    }
  }

  Color get bgColor {
    switch (this) {
      case TipoActividadInicial.juego:
        return const Color(0xFFECFDF5);
      case TipoActividadInicial.video:
        return const Color(0xFFFEF2F2);
      case TipoActividadInicial.imagen:
        return const Color(0xFFF5F3FF);
      case TipoActividadInicial.actividad:
        return const Color(0xFFFFFBEB);
    }
  }

  static TipoActividadInicial fromString(String? v) {
    switch (v?.toLowerCase()) {
      case 'video':
        return TipoActividadInicial.video;
      case 'imagen':
        return TipoActividadInicial.imagen;
      case 'actividad':
        return TipoActividadInicial.actividad;
      case 'juego':
      default:
        return TipoActividadInicial.juego;
    }
  }
}

class ElementoInteractivoInicial {
  final int id;
  final String nombre;
  final String emoji;
  final String? pista;
  final bool? esCorrecta;
  final String? zonaCorrecta;
  final String? categoria;

  ElementoInteractivoInicial({
    required this.id,
    required this.nombre,
    required this.emoji,
    this.pista,
    this.esCorrecta,
    this.zonaCorrecta,
    this.categoria,
  });

  factory ElementoInteractivoInicial.fromJson(Map<String, dynamic> j) {
    return ElementoInteractivoInicial(
      id: _int(j['id']),
      nombre: j['nombre']?.toString() ?? '',
      emoji: j['emoji']?.toString() ?? '⭐',
      pista: j['pista']?.toString(),
      esCorrecta: j['es_correcta'] is bool ? j['es_correcta'] as bool : null,
      zonaCorrecta: j['zona_correcta']?.toString(),
      categoria: j['categoria']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'emoji': emoji,
    if (pista != null) 'pista': pista,
    if (esCorrecta != null) 'es_correcta': esCorrecta,
    if (zonaCorrecta != null) 'zona_correcta': zonaCorrecta,
    if (categoria != null) 'categoria': categoria,
  };
}

class ZonaArrastrarInicial {
  final String id;
  final String nombre;
  final String emoji;
  final String color;

  ZonaArrastrarInicial({
    required this.id,
    required this.nombre,
    required this.emoji,
    required this.color,
  });

  factory ZonaArrastrarInicial.fromJson(Map<String, dynamic> j) {
    return ZonaArrastrarInicial(
      id: j['id']?.toString() ?? '',
      nombre: j['nombre']?.toString() ?? '',
      emoji: j['emoji']?.toString() ?? '📁',
      color: j['color']?.toString() ?? '#6366F1',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'emoji': emoji,
    'color': color,
  };
}

class ContenidoInteractivoInicial {
  final String tipoInteraccion; // 'memorama' | 'adivinanza' | 'arrastrar' | 'tarjetas_exploracion'
  final String instruccion;
  final List<ElementoInteractivoInicial> elementos;
  final List<ZonaArrastrarInicial> zonas;
  final String? retoEnCasa;
  final String? recompensa;

  ContenidoInteractivoInicial({
    required this.tipoInteraccion,
    required this.instruccion,
    this.elementos = const [],
    this.zonas = const [],
    this.retoEnCasa,
    this.recompensa,
  });

  factory ContenidoInteractivoInicial.fromJson(Map<String, dynamic> j) {
    return ContenidoInteractivoInicial(
      tipoInteraccion: j['tipo_interaccion']?.toString() ?? 'juego',
      instruccion: j['instruccion']?.toString() ?? '',
      elementos: (j['elementos'] as List?)
              ?.map((e) => ElementoInteractivoInicial.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      zonas: (j['zonas'] as List?)
              ?.map((z) => ZonaArrastrarInicial.fromJson(z as Map<String, dynamic>))
              .toList() ??
          [],
      retoEnCasa: j['reto_en_casa']?.toString(),
      recompensa: j['recompensa']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'tipo_interaccion': tipoInteraccion,
    'instruccion': instruccion,
    'elementos': elementos.map((e) => e.toJson()).toList(),
    if (zonas.isNotEmpty) 'zonas': zonas.map((z) => z.toJson()).toList(),
    if (retoEnCasa != null) 'reto_en_casa': retoEnCasa,
    if (recompensa != null) 'recompensa': recompensa,
  };
}

class PropuestaActividadIA {
  final String titulo;
  final String descripcion;
  final TipoActividadInicial tipo;
  final String emoji;
  final String colorFondo;
  final String? sugerenciaYoutubeQuery;
  final ContenidoInteractivoInicial? contenidoInteractivo;

  PropuestaActividadIA({
    required this.titulo,
    required this.descripcion,
    required this.tipo,
    required this.emoji,
    required this.colorFondo,
    this.sugerenciaYoutubeQuery,
    this.contenidoInteractivo,
  });

  factory PropuestaActividadIA.fromJson(Map<String, dynamic> j) {
    return PropuestaActividadIA(
      titulo: j['titulo']?.toString() ?? '',
      descripcion: j['descripcion']?.toString() ?? '',
      tipo: TipoActividadInicialX.fromString(j['tipo']?.toString()),
      emoji: j['emoji']?.toString() ?? '🌟',
      colorFondo: j['color_fondo']?.toString() ?? '#6366F1',
      sugerenciaYoutubeQuery: j['sugerencia_youtube_query']?.toString(),
      contenidoInteractivo: j['contenido_interactivo'] != null && j['contenido_interactivo'] is Map
          ? ContenidoInteractivoInicial.fromJson(j['contenido_interactivo'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ActividadInicial {
  final int id;
  final int gradoMateriaId;
  final String campoCodigo;
  final TipoActividadInicial tipo;
  final String titulo;
  final String? descripcion;
  final String? url;
  final String emoji;
  final String colorFondo;
  final ContenidoInteractivoInicial? contenidoInteractivo;
  final int orden;
  final bool activo;
  final int? creadoPor;
  final int? gradoId;
  final String? gradoNombre;
  final String? createdAt;
  final String? updatedAt;

  ActividadInicial({
    required this.id,
    required this.gradoMateriaId,
    required this.campoCodigo,
    required this.tipo,
    required this.titulo,
    this.descripcion,
    this.url,
    required this.emoji,
    required this.colorFondo,
    this.contenidoInteractivo,
    required this.orden,
    required this.activo,
    this.creadoPor,
    this.gradoId,
    this.gradoNombre,
    this.createdAt,
    this.updatedAt,
  });

  factory ActividadInicial.fromJson(Map<String, dynamic> j) {
    ContenidoInteractivoInicial? contInter;
    if (j['contenido_interactivo'] != null && j['contenido_interactivo'] is Map) {
      contInter = ContenidoInteractivoInicial.fromJson(
        j['contenido_interactivo'] as Map<String, dynamic>,
      );
    }

    return ActividadInicial(
      id: _int(j['id']),
      gradoMateriaId: _int(j['grado_materia_id']),
      campoCodigo: j['campo_codigo']?.toString() ?? 'INI-COM',
      tipo: TipoActividadInicialX.fromString(j['tipo']?.toString()),
      titulo: j['titulo']?.toString() ?? '',
      descripcion: j['descripcion']?.toString(),
      url: j['url']?.toString(),
      emoji: j['emoji']?.toString() ?? '🌟',
      colorFondo: j['color_fondo']?.toString() ?? '#6366F1',
      contenidoInteractivo: contInter,
      orden: _int(j['orden']),
      activo: j['activo'] == true || j['activo'] == 1,
      creadoPor: j['creado_por'] != null ? _int(j['creado_por']) : null,
      gradoId: j['grado_id'] != null ? _int(j['grado_id']) : null,
      gradoNombre: j['grado_nombre']?.toString(),
      createdAt: j['created_at']?.toString(),
      updatedAt: j['updated_at']?.toString(),
    );
  }

  Color get colorParsed {
    try {
      final hex = colorFondo.replaceAll('#', '');
      if (hex.length == 6) {
        return Color(int.parse('0xFF$hex'));
      }
    } catch (_) {}
    return const Color(0xFF6366F1);
  }

  String? get youtubeThumbnail {
    if (tipo != TipoActividadInicial.video || url == null) return null;
    final regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(url!);
    if (match != null && match.groupCount >= 1) {
      final videoId = match.group(1);
      return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
    }
    return null;
  }
}

class CampoInicial {
  final String codigo;
  final String nombre;
  final String colorHex;
  final Color color;
  final String emoji;
  final IconData icon;
  final String descripcion;

  const CampoInicial({
    required this.codigo,
    required this.nombre,
    required this.colorHex,
    required this.color,
    required this.emoji,
    required this.icon,
    required this.descripcion,
  });

  static const List<CampoInicial> campos = [
    CampoInicial(
      codigo: 'INI-COM',
      nombre: 'Comunicación, Lenguajes y Artes',
      colorHex: '#6366F1',
      color: Color(0xFF6366F1),
      emoji: '🎨',
      icon: Icons.record_voice_over_rounded,
      descripcion: 'Expresión oral, cuentos, canciones, dramatización, grafomotricidad y artes plásticas.',
    ),
    CampoInicial(
      codigo: 'INI-CON',
      nombre: 'Conocimiento y Producción',
      colorHex: '#0EA5E9',
      color: Color(0xFF0EA5E9),
      emoji: '🧠',
      icon: Icons.psychology_rounded,
      descripcion: 'Nociones lógico-matemáticas, formas, tamaños, colores, números y exploración.',
    ),
    CampoInicial(
      codigo: 'INI-BIO',
      nombre: 'Desarrollo Bio-Psicomotriz',
      colorHex: '#22C55E',
      color: Color(0xFF22C55E),
      emoji: '🏃',
      icon: Icons.directions_run_rounded,
      descripcion: 'Motricidad gruesa y fina, hábitos de higiene, cuerpo humano, salud y naturaleza.',
    ),
    CampoInicial(
      codigo: 'INI-SOC',
      nombre: 'Socio-Cultural y Espiritual',
      colorHex: '#F59E0B',
      color: Color(0xFFF59E0B),
      emoji: '❤️',
      icon: Icons.favorite_rounded,
      descripcion: 'Valores comunitarios, convivencia, familia, respeto, identidad y afecto.',
    ),
  ];

  static CampoInicial porCodigo(String codigo) {
    return campos.firstWhere(
      (c) => c.codigo == codigo,
      orElse: () => campos.first,
    );
  }
}
