// models/inicial_evaluacion_docente.dart
import 'package:flutter/material.dart';

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

/// Escala cualitativa oficial para calificar prácticas y tareas en Nivel Inicial
class EscalaCualitativaItem {
  final String key;
  final String label;
  final String emoji;
  final Color color;
  final String descripcion;

  const EscalaCualitativaItem({
    required this.key,
    required this.label,
    required this.emoji,
    required this.color,
    required this.descripcion,
  });

  static const List<EscalaCualitativaItem> valores = [
    EscalaCualitativaItem(
      key: 'muy_bien',
      label: 'Muy Bien',
      emoji: '🌟',
      color: Color(0xFF16A34A),
      descripcion: 'Logro pleno de la actividad con autonomía',
    ),
    EscalaCualitativaItem(
      key: 'bien',
      label: 'Bien',
      emoji: '👍',
      color: Color(0xFF0288D1),
      descripcion: 'Realizó la práctica satisfactoriamente',
    ),
    EscalaCualitativaItem(
      key: 'regular',
      label: 'Regular',
      emoji: '💡',
      color: Color(0xFFF59E0B),
      descripcion: 'En proceso de desarrollo / completó parcialmente',
    ),
    EscalaCualitativaItem(
      key: 'apoyo',
      label: 'Necesita Apoyo',
      emoji: '🤝',
      color: Color(0xFF8B5CF6),
      descripcion: 'Requiere acompañamiento adicional en casa o aula',
    ),
  ];

  static EscalaCualitativaItem? porKey(String? k) {
    if (k == null) return null;
    return valores.firstWhere(
      (e) => e.key == k,
      orElse: () => valores.first,
    );
  }
}

/// Niveles de Logro oficiales para listas de cotejo en Bolivia (ED, DA, DO, DP)
class NivelLogro {
  final int id;
  final String nombre;
  final String codigo; // 'ED' | 'DA' | 'DO' | 'DP'
  final String descripcion;
  final int orden;
  final String color;
  final bool activo;

  NivelLogro({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.descripcion,
    required this.orden,
    required this.color,
    required this.activo,
  });

  Color get colorParsed {
    try {
      final hex = color.replaceAll('#', '');
      if (hex.length == 6) {
        return Color(int.parse('0xFF$hex'));
      }
    } catch (_) {}
    return const Color(0xFF0288D1);
  }

  factory NivelLogro.fromJson(Map<String, dynamic> j) => NivelLogro(
    id: _int(j['id']),
    nombre: j['nombre']?.toString() ?? '',
    codigo: j['codigo']?.toString() ?? 'ED',
    descripcion: j['descripcion']?.toString() ?? '',
    orden: _int(j['orden']),
    color: j['color']?.toString() ?? '#0288D1',
    activo: j['activo'] == true || j['activo'] == 1,
  );
}

/// Indicador de logro asociado a un Campo de Saberes
class IndicadorLogro {
  final int id;
  final int gradoMateriaId;
  final int? materiaId;
  final String? campoCodigo;
  final String? campoNombre;
  final int? periodoEvaluacionId;
  final String? periodoNombre;
  final String descripcion;
  final int orden;
  final bool activo;

  IndicadorLogro({
    required this.id,
    required this.gradoMateriaId,
    this.materiaId,
    this.campoCodigo,
    this.campoNombre,
    this.periodoEvaluacionId,
    this.periodoNombre,
    required this.descripcion,
    required this.orden,
    required this.activo,
  });

  factory IndicadorLogro.fromJson(Map<String, dynamic> j) => IndicadorLogro(
    id: _int(j['id']),
    gradoMateriaId: _int(j['grado_materia_id']),
    materiaId: j['materia_id'] != null ? _int(j['materia_id']) : null,
    campoCodigo: j['campo_codigo']?.toString(),
    campoNombre: j['campo_nombre']?.toString(),
    periodoEvaluacionId: j['periodo_evaluacion_id'] != null
        ? _int(j['periodo_evaluacion_id'])
        : null,
    periodoNombre: j['periodo_nombre']?.toString(),
    descripcion: j['descripcion']?.toString() ?? '',
    orden: _int(j['orden']),
    activo: j['activo'] == true || j['activo'] == 1,
  );
}

/// Registro en la matriz de cotejo para un estudiante e indicador
class RegistroCotejo {
  final int? id;
  final int matriculaId;
  final int indicadorLogroId;
  final int periodoEvaluacionId;
  final int? nivelLogroId;
  final String? observaciones;
  final String? nivelCodigo;
  final String? nivelNombre;
  final String? nivelColor;

  RegistroCotejo({
    this.id,
    required this.matriculaId,
    required this.indicadorLogroId,
    required this.periodoEvaluacionId,
    this.nivelLogroId,
    this.observaciones,
    this.nivelCodigo,
    this.nivelNombre,
    this.nivelColor,
  });

  factory RegistroCotejo.fromJson(Map<String, dynamic> j) => RegistroCotejo(
    id: j['id'] != null ? _int(j['id']) : null,
    matriculaId: _int(j['matricula_id']),
    indicadorLogroId: _int(j['indicador_logro_id']),
    periodoEvaluacionId: _int(j['periodo_evaluacion_id']),
    nivelLogroId: j['nivel_logro_id'] != null ? _int(j['nivel_logro_id']) : null,
    observaciones: j['observaciones']?.toString(),
    nivelCodigo: j['nivel_codigo']?.toString(),
    nivelNombre: j['nivel_nombre']?.toString(),
    nivelColor: j['nivel_color']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'matricula_id': matriculaId,
    'indicador_logro_id': indicadorLogroId,
    'periodo_evaluacion_id': periodoEvaluacionId,
    'nivel_logro_id': nivelLogroId,
    if (observaciones != null) 'observaciones': observaciones,
  };
}

/// Estudiante de Nivel Inicial
class EstudianteInicial {
  final int matriculaId;
  final String? codigoRude;
  final int estudianteId;
  final String nombres;
  final String apellidoPaterno;
  final String? apellidoMaterno;
  final String apellidos;
  final String? genero;
  final String? ci;
  final String? fotoUrl;

  EstudianteInicial({
    required this.matriculaId,
    this.codigoRude,
    required this.estudianteId,
    required this.nombres,
    required this.apellidoPaterno,
    this.apellidoMaterno,
    required this.apellidos,
    this.genero,
    this.ci,
    this.fotoUrl,
  });

  String get nombreCompleto => '$apellidos, $nombres';

  factory EstudianteInicial.fromJson(Map<String, dynamic> j) => EstudianteInicial(
    matriculaId: _int(j['matricula_id']),
    codigoRude: j['codigo_rude']?.toString(),
    estudianteId: _int(j['estudiante_id']),
    nombres: j['nombres']?.toString() ?? '',
    apellidoPaterno: j['apellido_paterno']?.toString() ?? '',
    apellidoMaterno: j['apellido_materno']?.toString(),
    apellidos: j['apellidos']?.toString() ??
        '${j['apellido_paterno'] ?? ''} ${j['apellido_materno'] ?? ''}'.trim(),
    genero: j['genero']?.toString(),
    ci: j['ci']?.toString(),
    fotoUrl: j['foto_url']?.toString(),
  );
}

/// Campo de Desarrollo dentro de la Matriz de Cotejo
class CampoCotejo {
  final int gradoMateriaId;
  final int? campoOrden;
  final int? materiaId;
  final String campoCodigo;
  final String campoNombre;

  CampoCotejo({
    required this.gradoMateriaId,
    this.campoOrden,
    this.materiaId,
    required this.campoCodigo,
    required this.campoNombre,
  });

  factory CampoCotejo.fromJson(Map<String, dynamic> j) => CampoCotejo(
    gradoMateriaId: _int(j['grado_materia_id']),
    campoOrden: j['campo_orden'] != null ? _int(j['campo_orden']) : null,
    materiaId: j['materia_id'] != null ? _int(j['materia_id']) : null,
    campoCodigo: j['campo_codigo']?.toString() ?? '',
    campoNombre: j['campo_nombre']?.toString() ?? '',
  );
}

/// Matriz de Cotejo completa para un paralelo y periodo
class MatrizCotejoData {
  final List<EstudianteInicial> estudiantes;
  final List<IndicadorLogro> indicadores;
  final List<RegistroCotejo> registros;
  final List<CampoCotejo> campos;

  MatrizCotejoData({
    required this.estudiantes,
    required this.indicadores,
    required this.registros,
    required this.campos,
  });

  factory MatrizCotejoData.fromJson(Map<String, dynamic> j) {
    return MatrizCotejoData(
      estudiantes: (j['estudiantes'] as List?)
              ?.map((e) => EstudianteInicial.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      indicadores: (j['indicadores'] as List?)
              ?.map((e) => IndicadorLogro.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      registros: (j['registros'] as List?)
              ?.map((e) => RegistroCotejo.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      campos: (j['campos'] as List?)
              ?.map((e) => CampoCotejo.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

/// Informe Cualitativo / Descriptivo del Estudiante de Inicial
class InformeCualitativo {
  final int? id;
  final int matriculaId;
  final int periodoEvaluacionId;
  final String texto;
  final bool generadoPorIa;
  final String estado; // 'borrador' | 'publicado' | 'pendiente'
  final String? observacionesDocente;
  final String? estudianteNombres;
  final String? estudianteApellidos;
  final String? codigoRude;
  final String? fechaPublicacion;
  final String? updatedAt;

  InformeCualitativo({
    this.id,
    required this.matriculaId,
    required this.periodoEvaluacionId,
    required this.texto,
    this.generadoPorIa = false,
    this.estado = 'borrador',
    this.observacionesDocente,
    this.estudianteNombres,
    this.estudianteApellidos,
    this.codigoRude,
    this.fechaPublicacion,
    this.updatedAt,
  });

  String get nombreEstudiante =>
      '${estudianteApellidos ?? ''} ${estudianteNombres ?? ''}'.trim();

  factory InformeCualitativo.fromJson(Map<String, dynamic> j) => InformeCualitativo(
    id: j['id'] != null ? _int(j['id']) : null,
    matriculaId: _int(j['matricula_id']),
    periodoEvaluacionId: _int(j['periodo_evaluacion_id']),
    texto: j['texto']?.toString() ?? '',
    generadoPorIa: j['generado_por_ia'] == true || j['generado_por_ia'] == 1,
    estado: j['estado']?.toString() ?? 'borrador',
    observacionesDocente: j['observaciones_docente']?.toString(),
    estudianteNombres: j['estudiante_nombres']?.toString(),
    estudianteApellidos: j['estudiante_apellidos']?.toString(),
    codigoRude: j['codigo_rude']?.toString(),
    fechaPublicacion: j['fecha_publicacion']?.toString(),
    updatedAt: j['updated_at']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'matricula_id': matriculaId,
    'periodo_evaluacion_id': periodoEvaluacionId,
    'texto': texto,
    if (observacionesDocente != null)
      'observaciones_docente': observacionesDocente,
    'estado': estado,
  };
}
