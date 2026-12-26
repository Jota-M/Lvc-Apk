// Models for Parent Libreta Escolar Electrónica, detailed evaluations,
// and Educación Inicial qualitative report.

double? _toDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

double _toDouble(dynamic v, [double fallback = 0]) =>
    _toDoubleOrNull(v) ?? fallback;

int? _toIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v.trim());
  return null;
}

int _toInt(dynamic v, [int fallback = 0]) => _toIntOrNull(v) ?? fallback;

bool? _toBoolOrNull(dynamic v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    final lower = v.trim().toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return null;
}

String _toStr(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v.toString();

/// Formatea una nota numérica sin decimales innecesarios (`85.0` → `'85'`,
/// `85.5` → `'85.5'`).
String formatNota(double v) {
  if ((v - v.roundToDouble()).abs() < 0.05) {
    return v.round().toString();
  }
  return v.toStringAsFixed(1);
}

class LibretaResumen {
  final int? trimestresPublicados;
  final int? totalMaterias;
  final int? trimestresConNota;
  final double? promedioActual;
  final int? aprobadas;
  final int? reprobadas;
  final int? sinNota;

  const LibretaResumen({
    this.trimestresPublicados,
    this.totalMaterias,
    this.trimestresConNota,
    this.promedioActual,
    this.aprobadas,
    this.reprobadas,
    this.sinNota,
  });

  factory LibretaResumen.fromJson(Map<String, dynamic> json) => LibretaResumen(
    trimestresPublicados: _toIntOrNull(json['trimestresPublicados']),
    totalMaterias: _toIntOrNull(json['totalMaterias']),
    trimestresConNota: _toIntOrNull(json['trimestresConNota']),
    promedioActual: _toDoubleOrNull(json['promedioActual']),
    aprobadas: _toIntOrNull(json['aprobadas']),
    reprobadas: _toIntOrNull(json['reprobadas']),
    sinNota: _toIntOrNull(json['sinNota']),
  );
}

class MateriaFusionComponente {
  final String codigo;
  final String nombre;
  final double porcentaje;
  final double? t1;
  final double? t2;
  final double? t3;

  const MateriaFusionComponente({
    required this.codigo,
    required this.nombre,
    required this.porcentaje,
    this.t1,
    this.t2,
    this.t3,
  });

  factory MateriaFusionComponente.fromJson(Map<String, dynamic> json) =>
      MateriaFusionComponente(
        codigo: _toStr(json['codigo']),
        nombre: _toStr(json['nombre']),
        porcentaje: _toDouble(json['porcentaje']),
        t1: _toDoubleOrNull(json['t1']),
        t2: _toDoubleOrNull(json['t2']),
        t3: _toDoubleOrNull(json['t3']),
      );
}

class MateriaFusionInfo {
  final List<MateriaFusionComponente> componentes;
  final Map<int, bool> incompleta;
  final Map<int, List<String>> faltantes;

  const MateriaFusionInfo({
    required this.componentes,
    required this.incompleta,
    required this.faltantes,
  });

  /// Aviso breve si algún trimestre fusionado está pendiente por falta de nota.
  String? get avisoIncompleto {
    for (final tri in const [3, 2, 1]) {
      if (incompleta[tri] == true) {
        final falt = faltantes[tri] ?? const [];
        if (falt.isNotEmpty) {
          return 'T$tri pendiente: falta nota de ${falt.join(', ')}';
        }
      }
    }
    return null;
  }

  factory MateriaFusionInfo.fromJson(Map<String, dynamic> json) {
    final rawComps = json['componentes'] as List? ?? const [];
    final componentes = rawComps
        .whereType<Map>()
        .map((e) => MateriaFusionComponente.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final incompleta = <int, bool>{};
    final rawIncompleta = json['incompleta'];
    if (rawIncompleta is Map) {
      rawIncompleta.forEach((k, v) {
        final key = _toIntOrNull(k);
        if (key != null) {
          incompleta[key] = _toBoolOrNull(v) ?? false;
        }
      });
    }

    final faltantes = <int, List<String>>{};
    final rawFaltantes = json['faltantes'];
    if (rawFaltantes is Map) {
      rawFaltantes.forEach((k, v) {
        final key = _toIntOrNull(k);
        if (key != null && v is List) {
          faltantes[key] = v
              .map((item) => _toStr(item).trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }
      });
    }

    return MateriaFusionInfo(
      componentes: componentes,
      incompleta: incompleta,
      faltantes: faltantes,
    );
  }
}

class MateriaLibretaItem {
  final String nombre;
  final String codigo;
  final int ordenOficial;
  final double t1;
  final double t2;
  final double t3;
  final bool tiene1;
  final bool tiene2;
  final bool tiene3;
  final bool tieneTodos;
  final double notaMinima;
  final bool? aprobadoAnual;
  final double promedioNumeral;
  final String promedioLiteral;
  final MateriaFusionInfo? fusion;

  const MateriaLibretaItem({
    required this.nombre,
    required this.codigo,
    required this.ordenOficial,
    required this.t1,
    required this.t2,
    required this.t3,
    required this.tiene1,
    required this.tiene2,
    required this.tiene3,
    required this.tieneTodos,
    required this.notaMinima,
    this.aprobadoAnual,
    required this.promedioNumeral,
    required this.promedioLiteral,
    this.fusion,
  });

  factory MateriaLibretaItem.fromJson(Map<String, dynamic> json) {
    final rawFusion = json['fusion'];
    return MateriaLibretaItem(
      nombre: _toStr(json['nombre']),
      codigo: _toStr(json['codigo']),
      ordenOficial: _toInt(json['ordenOficial']),
      t1: _toDouble(json['t1']),
      t2: _toDouble(json['t2']),
      t3: _toDouble(json['t3']),
      tiene1: _toBoolOrNull(json['tiene1']) ?? false,
      tiene2: _toBoolOrNull(json['tiene2']) ?? false,
      tiene3: _toBoolOrNull(json['tiene3']) ?? false,
      tieneTodos: _toBoolOrNull(json['tieneTodos']) ?? false,
      notaMinima: _toDouble(json['notaMinima'], 51),
      aprobadoAnual: _toBoolOrNull(json['aprobadoAnual']),
      promedioNumeral: _toDouble(json['promedioNumeral']),
      promedioLiteral: _toStr(json['promedioLiteral'], '—'),
      fusion: rawFusion is Map
          ? MateriaFusionInfo.fromJson(Map<String, dynamic>.from(rawFusion))
          : null,
    );
  }
}

class CampoLibretaGrupo {
  final String key;
  final String titulo;
  final int orden;
  final List<MateriaLibretaItem> materias;

  const CampoLibretaGrupo({
    required this.key,
    required this.titulo,
    required this.orden,
    required this.materias,
  });

  factory CampoLibretaGrupo.fromJson(Map<String, dynamic> json) {
    final rawMaterias = json['materias'] as List? ?? const [];
    return CampoLibretaGrupo(
      key: _toStr(json['key']),
      titulo: _toStr(json['titulo']),
      orden: _toInt(json['orden']),
      materias: rawMaterias
          .whereType<Map>()
          .map((e) => MateriaLibretaItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MateriaApoyoItem {
  final String nombre;
  final String codigo;
  final String campo;
  final double t1;
  final double t2;
  final double t3;
  final bool tiene1;
  final bool tiene2;
  final bool tiene3;
  final bool tieneTodos;
  final double promedioNumeral;
  final String promedioLiteral;

  const MateriaApoyoItem({
    required this.nombre,
    required this.codigo,
    required this.campo,
    required this.t1,
    required this.t2,
    required this.t3,
    required this.tiene1,
    required this.tiene2,
    required this.tiene3,
    required this.tieneTodos,
    required this.promedioNumeral,
    required this.promedioLiteral,
  });

  factory MateriaApoyoItem.fromJson(Map<String, dynamic> json) =>
      MateriaApoyoItem(
        nombre: _toStr(json['nombre']),
        codigo: _toStr(json['codigo']),
        campo: _toStr(json['campo']),
        t1: _toDouble(json['t1']),
        t2: _toDouble(json['t2']),
        t3: _toDouble(json['t3']),
        tiene1: _toBoolOrNull(json['tiene1']) ?? false,
        tiene2: _toBoolOrNull(json['tiene2']) ?? false,
        tiene3: _toBoolOrNull(json['tiene3']) ?? false,
        tieneTodos: _toBoolOrNull(json['tieneTodos']) ?? false,
        promedioNumeral: _toDouble(json['promedioNumeral']),
        promedioLiteral: _toStr(json['promedioLiteral'], '—'),
      );
}

class LibretaEscolarData {
  final String nivelTipo; // 'inicial' | 'primaria' | 'secundaria'
  final String gestion;
  final String turno;
  final String codigoRude;
  final String nombreCompleto;
  final String anioEscolaridad;
  final Map<int, String> informes;
  final String? informeAnual;
  final List<CampoLibretaGrupo> camposAgrupados;
  final String? informePromocion;
  final List<MateriaApoyoItem> materiasApoyo;
  final LibretaResumen resumen;

  const LibretaEscolarData({
    required this.nivelTipo,
    required this.gestion,
    required this.turno,
    required this.codigoRude,
    required this.nombreCompleto,
    required this.anioEscolaridad,
    this.informes = const {},
    this.informeAnual,
    this.camposAgrupados = const [],
    this.informePromocion,
    this.materiasApoyo = const [],
    this.resumen = const LibretaResumen(),
  });

  bool get esInicial => nivelTipo == 'inicial';

  factory LibretaEscolarData.fromJson(Map<String, dynamic> json) {
    final informes = <int, String>{};
    final rawInformes = json['informes'];
    if (rawInformes is Map) {
      rawInformes.forEach((k, v) {
        final key = _toIntOrNull(k);
        if (key != null && v != null) {
          informes[key] = v.toString();
        }
      });
    }

    final rawCampos = json['camposAgrupados'] as List? ?? const [];
    final rawApoyo = json['materiasApoyo'] as List? ?? const [];
    final rawResumen = json['resumen'];
    final nivelRaw = _toStr(json['nivelTipo'], 'secundaria').toLowerCase();
    final nivelNormalizado = (nivelRaw == 'inicial' ||
            nivelRaw == 'primaria' ||
            nivelRaw == 'secundaria')
        ? nivelRaw
        : (nivelRaw.contains('inicial')
            ? 'inicial'
            : (nivelRaw.contains('primaria') ? 'primaria' : 'secundaria'));

    return LibretaEscolarData(
      nivelTipo: nivelNormalizado,
      gestion: _toStr(json['gestion']),
      turno: _toStr(json['turno']),
      codigoRude: _toStr(json['codigoRude']),
      nombreCompleto: _toStr(json['nombreCompleto']),
      anioEscolaridad: _toStr(json['anioEscolaridad']),
      informes: informes,
      informeAnual: json['informeAnual']?.toString(),
      camposAgrupados: rawCampos
          .whereType<Map>()
          .map((e) => CampoLibretaGrupo.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      informePromocion: json['informePromocion']?.toString(),
      materiasApoyo: rawApoyo
          .whereType<Map>()
          .map((e) => MateriaApoyoItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      resumen: rawResumen is Map
          ? LibretaResumen.fromJson(Map<String, dynamic>.from(rawResumen))
          : const LibretaResumen(),
    );
  }
}

class CalificacionEvaluacionPadre {
  final int evaluacionId;
  final int matriculaId;
  final double? puntajeObtenido;
  final double puntajeMaximo;
  final bool estaAusente;
  final String? observacion;
  final String evaluacionNombre;
  final String? evaluacionTipo;
  final String? evaluacionFecha;
  final String? dimensionNombre;
  final String? dimensionCodigo;
  final String? materiaCodigo;
  final String? materiaNombre;
  final bool? visibleParaPadres;

  const CalificacionEvaluacionPadre({
    required this.evaluacionId,
    required this.matriculaId,
    this.puntajeObtenido,
    this.puntajeMaximo = 100,
    this.estaAusente = false,
    this.observacion,
    required this.evaluacionNombre,
    this.evaluacionTipo,
    this.evaluacionFecha,
    this.dimensionNombre,
    this.dimensionCodigo,
    this.materiaCodigo,
    this.materiaNombre,
    this.visibleParaPadres,
  });

  factory CalificacionEvaluacionPadre.fromJson(Map<String, dynamic> json) =>
      CalificacionEvaluacionPadre(
        evaluacionId: _toInt(json['evaluacion_id']),
        matriculaId: _toInt(json['matricula_id']),
        puntajeObtenido: _toDoubleOrNull(json['puntaje_obtenido']),
        puntajeMaximo: _toDouble(json['puntaje_maximo'], 100),
        estaAusente: _toBoolOrNull(json['esta_ausente']) ?? false,
        observacion: json['observacion']?.toString(),
        evaluacionNombre: _toStr(json['evaluacion_nombre'], 'Evaluación'),
        evaluacionTipo: json['evaluacion_tipo']?.toString(),
        evaluacionFecha: json['evaluacion_fecha']?.toString(),
        dimensionNombre: json['dimension_nombre']?.toString(),
        dimensionCodigo: json['dimension_codigo']?.toString(),
        materiaCodigo: json['materia_codigo']?.toString(),
        materiaNombre: json['materia_nombre']?.toString(),
        visibleParaPadres: _toBoolOrNull(json['visible_para_padres']),
      );
}

class CotejoInicialItem {
  final int campoId;
  final String campoCodigo;
  final String campoNombre;
  final int indicadorId;
  final String indicadorDescripcion;
  final int indicadorOrden;
  final String? observaciones;
  final String? nivelCodigo;
  final String? nivelNombre;
  final String? nivelColor;

  const CotejoInicialItem({
    required this.campoId,
    required this.campoCodigo,
    required this.campoNombre,
    required this.indicadorId,
    required this.indicadorDescripcion,
    required this.indicadorOrden,
    this.observaciones,
    this.nivelCodigo,
    this.nivelNombre,
    this.nivelColor,
  });

  factory CotejoInicialItem.fromJson(Map<String, dynamic> json) =>
      CotejoInicialItem(
        campoId: _toInt(json['campo_id']),
        campoCodigo: _toStr(json['campo_codigo'], 'GENERAL'),
        campoNombre: _toStr(json['campo_nombre'], 'General'),
        indicadorId: _toInt(json['indicador_id']),
        indicadorDescripcion: _toStr(json['indicador_descripcion']),
        indicadorOrden: _toInt(json['indicador_orden']),
        observaciones: json['observaciones']?.toString(),
        nivelCodigo: json['nivel_codigo']?.toString(),
        nivelNombre: json['nivel_nombre']?.toString(),
        nivelColor: json['nivel_color']?.toString(),
      );
}

class InformeCualitativoInicial {
  final String textoInforme;
  final bool publicado;

  const InformeCualitativoInicial({
    required this.textoInforme,
    required this.publicado,
  });

  factory InformeCualitativoInicial.fromJson(Map<String, dynamic> json) {
    final texto = json['texto_informe'] ??
        json['informe_final'] ??
        json['contenido'] ??
        json['texto'] ??
        '';
    return InformeCualitativoInicial(
      textoInforme: _toStr(texto).trim(),
      publicado: _toBoolOrNull(json['publicado']) ?? true,
    );
  }
}
