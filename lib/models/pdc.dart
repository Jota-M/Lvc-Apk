// lib/models/pdc.dart

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

bool _bool(dynamic v, [bool def = false]) {
  if (v == null) return def;
  if (v is bool) return v;
  if (v is int) return v == 1;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return def;
}

enum PdcEstado { borrador, finalizado }

extension PdcEstadoX on PdcEstado {
  String get valor =>
      this == PdcEstado.finalizado ? 'FINALIZADO' : 'BORRADOR';

  String get etiqueta =>
      this == PdcEstado.finalizado ? 'Finalizado' : 'Borrador';

  static PdcEstado fromString(String? v) =>
      (v?.toUpperCase() == 'FINALIZADO')
          ? PdcEstado.finalizado
          : PdcEstado.borrador;
}

enum PdcAlcanceRegenerar { todo, criterios, semana }

extension PdcAlcanceRegenerarX on PdcAlcanceRegenerar {
  String get valor {
    switch (this) {
      case PdcAlcanceRegenerar.criterios:
        return 'CRITERIOS';
      case PdcAlcanceRegenerar.semana:
        return 'SEMANA';
      case PdcAlcanceRegenerar.todo:
        return 'TODO';
    }
  }

  String get etiqueta {
    switch (this) {
      case PdcAlcanceRegenerar.criterios:
        return 'Solo criterios';
      case PdcAlcanceRegenerar.semana:
        return 'Una semana';
      case PdcAlcanceRegenerar.todo:
        return 'Todo el PDC';
    }
  }
}

class PdcMomentos {
  final String practica;
  final String teoria;
  final String valoracion;
  final String produccion;

  const PdcMomentos({
    required this.practica,
    required this.teoria,
    required this.valoracion,
    required this.produccion,
  });

  PdcMomentos copyWith({
    String? practica,
    String? teoria,
    String? valoracion,
    String? produccion,
  }) =>
      PdcMomentos(
        practica: practica ?? this.practica,
        teoria: teoria ?? this.teoria,
        valoracion: valoracion ?? this.valoracion,
        produccion: produccion ?? this.produccion,
      );

  factory PdcMomentos.fromJson(Map<String, dynamic> j) => PdcMomentos(
        practica: j['practica']?.toString() ?? '',
        teoria: j['teoria']?.toString() ?? '',
        valoracion: j['valoracion']?.toString() ?? '',
        produccion: j['produccion']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'practica': practica,
        'teoria': teoria,
        'valoracion': valoracion,
        'produccion': produccion,
      };
}

class PdcBloque {
  final String titulo;
  final List<String> contenidos;
  final PdcMomentos momentos;
  final String recursos;
  final String periodos;

  const PdcBloque({
    required this.titulo,
    required this.contenidos,
    required this.momentos,
    required this.recursos,
    required this.periodos,
  });

  PdcBloque copyWith({
    String? titulo,
    List<String>? contenidos,
    PdcMomentos? momentos,
    String? recursos,
    String? periodos,
  }) =>
      PdcBloque(
        titulo: titulo ?? this.titulo,
        contenidos: contenidos ?? this.contenidos,
        momentos: momentos ?? this.momentos,
        recursos: recursos ?? this.recursos,
        periodos: periodos ?? this.periodos,
      );

  factory PdcBloque.fromJson(Map<String, dynamic> j) => PdcBloque(
        titulo: j['titulo']?.toString() ?? '',
        contenidos: (j['contenidos'] as List? ?? [])
            .map((e) => e.toString())
            .toList(),
        momentos: PdcMomentos.fromJson(
            (j['momentos'] as Map<String, dynamic>?) ?? {}),
        recursos: j['recursos']?.toString() ?? '',
        periodos: j['periodos']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'titulo': titulo,
        'contenidos': contenidos,
        'momentos': momentos.toJson(),
        'recursos': recursos,
        'periodos': periodos,
      };
}

class PdcCriterios {
  final List<String> ser;
  final List<String> saber;
  final List<String> hacer;

  const PdcCriterios({
    required this.ser,
    required this.saber,
    required this.hacer,
  });

  PdcCriterios copyWith({
    List<String>? ser,
    List<String>? saber,
    List<String>? hacer,
  }) =>
      PdcCriterios(
        ser: ser ?? this.ser,
        saber: saber ?? this.saber,
        hacer: hacer ?? this.hacer,
      );

  factory PdcCriterios.fromJson(Map<String, dynamic> j) => PdcCriterios(
        ser: (j['SER'] as List? ?? []).map((e) => e.toString()).toList(),
        saber: (j['SABER'] as List? ?? []).map((e) => e.toString()).toList(),
        hacer: (j['HACER'] as List? ?? []).map((e) => e.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'SER': ser,
        'SABER': saber,
        'HACER': hacer,
      };
}

class PdcAdaptacionSignificativa {
  final String contenido;
  final String necesidad;
  final String adaptacion;
  final String criterio;

  const PdcAdaptacionSignificativa({
    required this.contenido,
    required this.necesidad,
    required this.adaptacion,
    required this.criterio,
  });

  PdcAdaptacionSignificativa copyWith({
    String? contenido,
    String? necesidad,
    String? adaptacion,
    String? criterio,
  }) =>
      PdcAdaptacionSignificativa(
        contenido: contenido ?? this.contenido,
        necesidad: necesidad ?? this.necesidad,
        adaptacion: adaptacion ?? this.adaptacion,
        criterio: criterio ?? this.criterio,
      );

  factory PdcAdaptacionSignificativa.fromJson(Map<String, dynamic> j) =>
      PdcAdaptacionSignificativa(
        contenido: j['contenido']?.toString() ?? '',
        necesidad: j['necesidad']?.toString() ?? '',
        adaptacion: j['adaptacion']?.toString() ?? '',
        criterio: j['criterio']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'contenido': contenido,
        'necesidad': necesidad,
        'adaptacion': adaptacion,
        'criterio': criterio,
      };
}

class PdcContenido {
  final String? objetivoHolisticoNivel;
  final String objetivoAprendizaje;
  final List<PdcBloque> bloques;
  final PdcCriterios criterios;
  final String? adaptacionesGenerales;
  final List<PdcAdaptacionSignificativa>? adaptacionesSignificativas;

  const PdcContenido({
    this.objetivoHolisticoNivel,
    required this.objetivoAprendizaje,
    required this.bloques,
    required this.criterios,
    this.adaptacionesGenerales,
    this.adaptacionesSignificativas,
  });

  PdcContenido copyWith({
    String? objetivoHolisticoNivel,
    String? objetivoAprendizaje,
    List<PdcBloque>? bloques,
    PdcCriterios? criterios,
    String? adaptacionesGenerales,
    List<PdcAdaptacionSignificativa>? adaptacionesSignificativas,
  }) =>
      PdcContenido(
        objetivoHolisticoNivel:
            objetivoHolisticoNivel ?? this.objetivoHolisticoNivel,
        objetivoAprendizaje: objetivoAprendizaje ?? this.objetivoAprendizaje,
        bloques: bloques ?? this.bloques,
        criterios: criterios ?? this.criterios,
        adaptacionesGenerales:
            adaptacionesGenerales ?? this.adaptacionesGenerales,
        adaptacionesSignificativas:
            adaptacionesSignificativas ?? this.adaptacionesSignificativas,
      );

  factory PdcContenido.fromJson(Map<String, dynamic> j) => PdcContenido(
        objetivoHolisticoNivel: j['objetivo_holistico_nivel']?.toString(),
        objetivoAprendizaje: j['objetivo_aprendizaje']?.toString() ?? '',
        bloques: (j['bloques'] as List? ?? [])
            .map((e) => PdcBloque.fromJson(e as Map<String, dynamic>))
            .toList(),
        criterios: PdcCriterios.fromJson(
            (j['criterios'] as Map<String, dynamic>?) ?? {}),
        adaptacionesGenerales: j['adaptaciones_generales']?.toString(),
        adaptacionesSignificativas: j['adaptaciones_significativas'] == null
            ? null
            : (j['adaptaciones_significativas'] as List)
                .map((e) => PdcAdaptacionSignificativa.fromJson(
                    e as Map<String, dynamic>))
                .toList(),
      );

  Map<String, dynamic> toJson() => {
        'objetivo_holistico_nivel': objetivoHolisticoNivel,
        'objetivo_aprendizaje': objetivoAprendizaje,
        'bloques': bloques.map((b) => b.toJson()).toList(),
        'criterios': criterios.toJson(),
        'adaptaciones_generales': adaptacionesGenerales,
        'adaptaciones_significativas': adaptacionesSignificativas
            ?.map((a) => a.toJson())
            .toList(),
      };
}

class PdcResumen {
  final int id;
  final int docenteId;
  final int periodoAcademicoId;
  final int gradoMateriaId;
  final String nivel;
  final int numero;
  final int trimestre;
  final String fechaInicio;
  final String fechaFin;
  final int semanas;
  final String contenidosInput;
  final PdcEstado estado;
  final int version;
  final bool puedeDeshacer;
  final String creadoEn;
  final String actualizadoEn;
  final String gradoNombre;
  final String nivelNombre;
  final String materiaNombre;
  final String periodoNombre;

  const PdcResumen({
    required this.id,
    required this.docenteId,
    required this.periodoAcademicoId,
    required this.gradoMateriaId,
    required this.nivel,
    required this.numero,
    required this.trimestre,
    required this.fechaInicio,
    required this.fechaFin,
    required this.semanas,
    required this.contenidosInput,
    required this.estado,
    required this.version,
    required this.puedeDeshacer,
    required this.creadoEn,
    required this.actualizadoEn,
    required this.gradoNombre,
    required this.nivelNombre,
    required this.materiaNombre,
    required this.periodoNombre,
  });

  factory PdcResumen.fromJson(Map<String, dynamic> j) => PdcResumen(
        id: _int(j['id']),
        docenteId: _int(j['docente_id']),
        periodoAcademicoId: _int(j['periodo_academico_id']),
        gradoMateriaId: _int(j['grado_materia_id']),
        nivel: j['nivel']?.toString() ?? '',
        numero: _int(j['numero'], 1),
        trimestre: _int(j['trimestre'], 1),
        fechaInicio: j['fecha_inicio']?.toString() ?? '',
        fechaFin: j['fecha_fin']?.toString() ?? '',
        semanas: _int(j['semanas'], 1),
        contenidosInput: j['contenidos_input']?.toString() ?? '',
        estado: PdcEstadoX.fromString(j['estado']?.toString()),
        version: _int(j['version'], 1),
        puedeDeshacer: _bool(j['puede_deshacer']),
        creadoEn: j['creado_en']?.toString() ?? '',
        actualizadoEn: j['actualizado_en']?.toString() ?? '',
        gradoNombre: j['grado_nombre']?.toString() ?? '',
        nivelNombre: j['nivel_nombre']?.toString() ?? '',
        materiaNombre: j['materia_nombre']?.toString() ?? '',
        periodoNombre: j['periodo_nombre']?.toString() ?? '',
      );
}

class PdcDetalle extends PdcResumen {
  final String? promptAdicional;
  final bool conAdaptacionesGenerales;
  final bool conAdaptacionesSignificativas;
  final PdcContenido contenido;
  final int schemaVersion;
  final String docenteNombres;
  final String docenteApellidos;

  const PdcDetalle({
    required super.id,
    required super.docenteId,
    required super.periodoAcademicoId,
    required super.gradoMateriaId,
    required super.nivel,
    required super.numero,
    required super.trimestre,
    required super.fechaInicio,
    required super.fechaFin,
    required super.semanas,
    required super.contenidosInput,
    required super.estado,
    required super.version,
    required super.puedeDeshacer,
    required super.creadoEn,
    required super.actualizadoEn,
    required super.gradoNombre,
    required super.nivelNombre,
    required super.materiaNombre,
    required super.periodoNombre,
    this.promptAdicional,
    required this.conAdaptacionesGenerales,
    required this.conAdaptacionesSignificativas,
    required this.contenido,
    required this.schemaVersion,
    required this.docenteNombres,
    required this.docenteApellidos,
  });

  factory PdcDetalle.fromJson(Map<String, dynamic> j) => PdcDetalle(
        id: _int(j['id']),
        docenteId: _int(j['docente_id']),
        periodoAcademicoId: _int(j['periodo_academico_id']),
        gradoMateriaId: _int(j['grado_materia_id']),
        nivel: j['nivel']?.toString() ?? '',
        numero: _int(j['numero'], 1),
        trimestre: _int(j['trimestre'], 1),
        fechaInicio: j['fecha_inicio']?.toString() ?? '',
        fechaFin: j['fecha_fin']?.toString() ?? '',
        semanas: _int(j['semanas'], 1),
        contenidosInput: j['contenidos_input']?.toString() ?? '',
        estado: PdcEstadoX.fromString(j['estado']?.toString()),
        version: _int(j['version'], 1),
        puedeDeshacer: _bool(j['puede_deshacer']),
        creadoEn: j['creado_en']?.toString() ?? '',
        actualizadoEn: j['actualizado_en']?.toString() ?? '',
        gradoNombre: j['grado_nombre']?.toString() ?? '',
        nivelNombre: j['nivel_nombre']?.toString() ?? '',
        materiaNombre: j['materia_nombre']?.toString() ?? '',
        periodoNombre: j['periodo_nombre']?.toString() ?? '',
        promptAdicional: j['prompt_adicional']?.toString(),
        conAdaptacionesGenerales: _bool(j['con_adaptaciones_generales']),
        conAdaptacionesSignificativas:
            _bool(j['con_adaptaciones_significativas']),
        contenido: PdcContenido.fromJson(
            (j['contenido'] as Map<String, dynamic>?) ?? {}),
        schemaVersion: _int(j['schema_version'], 1),
        docenteNombres: j['docente_nombres']?.toString() ?? '',
        docenteApellidos: j['docente_apellidos']?.toString() ?? '',
      );
}

class PdcCuota {
  final int limite;
  final int usadas;
  final int restantes;
  final String reiniciaEl;

  const PdcCuota({
    required this.limite,
    required this.usadas,
    required this.restantes,
    required this.reiniciaEl,
  });

  factory PdcCuota.fromJson(Map<String, dynamic> j) => PdcCuota(
        limite: _int(j['limite']),
        usadas: _int(j['usadas']),
        restantes: _int(j['restantes']),
        reiniciaEl: j['reinicia_el']?.toString() ?? '',
      );
}

class PdcOpcionDocente {
  final int gradoMateriaId;
  final int periodoAcademicoId;
  final int gradoId;
  final String gradoNombre;
  final int gradoOrden;
  final String nivelNombre;
  final String nivelCodigo;
  final int materiaId;
  final String materiaNombre;
  final String materiaCodigo;
  final String periodoNombre;
  final bool periodoActivo;

  const PdcOpcionDocente({
    required this.gradoMateriaId,
    required this.periodoAcademicoId,
    required this.gradoId,
    required this.gradoNombre,
    required this.gradoOrden,
    required this.nivelNombre,
    required this.nivelCodigo,
    required this.materiaId,
    required this.materiaNombre,
    required this.materiaCodigo,
    required this.periodoNombre,
    required this.periodoActivo,
  });

  String get key => '$gradoMateriaId:$periodoAcademicoId';

  factory PdcOpcionDocente.fromJson(Map<String, dynamic> j) =>
      PdcOpcionDocente(
        gradoMateriaId: _int(j['grado_materia_id']),
        periodoAcademicoId: _int(j['periodo_academico_id']),
        gradoId: _int(j['grado_id']),
        gradoNombre: j['grado_nombre']?.toString() ?? '',
        gradoOrden: _int(j['grado_orden']),
        nivelNombre: j['nivel_nombre']?.toString() ?? '',
        nivelCodigo: j['nivel_codigo']?.toString() ?? '',
        materiaId: _int(j['materia_id']),
        materiaNombre: j['materia_nombre']?.toString() ?? '',
        materiaCodigo: j['materia_codigo']?.toString() ?? '',
        periodoNombre: j['periodo_nombre']?.toString() ?? '',
        periodoActivo: _bool(j['periodo_activo']),
      );
}

class PdcEstudianteAdaptacion {
  final String estudiante;
  final String dificultad;
  final String nivel;

  const PdcEstudianteAdaptacion({
    required this.estudiante,
    required this.dificultad,
    this.nivel = 'Nivel 1 Básico',
  });

  Map<String, dynamic> toJson() => {
        'estudiante': estudiante,
        'dificultad': dificultad,
        'nivel': nivel,
      };
}

class CrearPdcPayload {
  final int numero;
  final int trimestre;
  final int periodoAcademicoId;
  final int gradoMateriaId;
  final String fechaInicio;
  final String fechaFin;
  final int semanas;
  final String contenidos;
  final String? promptAdicional;
  final bool adaptacionesGenerales;
  final bool adaptacionesSignificativas;
  final List<PdcEstudianteAdaptacion> estudiantesAdaptaciones;

  const CrearPdcPayload({
    required this.numero,
    required this.trimestre,
    required this.periodoAcademicoId,
    required this.gradoMateriaId,
    required this.fechaInicio,
    required this.fechaFin,
    required this.semanas,
    required this.contenidos,
    this.promptAdicional,
    required this.adaptacionesGenerales,
    required this.adaptacionesSignificativas,
    this.estudiantesAdaptaciones = const [],
  });

  Map<String, dynamic> toJson() => {
        'numero': numero,
        'trimestre': trimestre,
        'periodo_academico_id': periodoAcademicoId,
        'grado_materia_id': gradoMateriaId,
        'fecha_inicio': fechaInicio,
        'fecha_fin': fechaFin,
        'semanas': semanas,
        'contenidos': contenidos,
        'prompt_adicional':
            (promptAdicional != null && promptAdicional!.trim().isNotEmpty)
                ? promptAdicional!.trim()
                : null,
        'adaptaciones_generales': adaptacionesGenerales,
        'adaptaciones_significativas': adaptacionesSignificativas,
        if (estudiantesAdaptaciones.isNotEmpty)
          'estudiantes_adaptaciones':
              estudiantesAdaptaciones.map((e) => e.toJson()).toList(),
      };
}

class PdcListaResponse {
  final List<PdcResumen> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const PdcListaResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PdcListaResponse.fromJson(Map<String, dynamic> j) {
    final pag = (j['pagination'] as Map<String, dynamic>?) ?? {};
    return PdcListaResponse(
      items: (j['items'] as List? ?? [])
          .map((e) => PdcResumen.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: _int(pag['total']),
      page: _int(pag['page'], 1),
      limit: _int(pag['limit'], 20),
      totalPages: _int(pag['totalPages'], 1),
    );
  }
}
