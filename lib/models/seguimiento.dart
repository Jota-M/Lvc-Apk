int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? def;
  return def;
}

/// Mismos 3 niveles que usa la web (NIVELES_RELEVANCIA en
/// seguimientoPedagogicoTypes.ts), con los mismos colores de marca.
enum NivelRelevancia { informativo, requiereAtencion, urgente }

extension NivelRelevanciaX on NivelRelevancia {
  static NivelRelevancia fromString(String? v) {
    switch (v) {
      case 'urgente':
        return NivelRelevancia.urgente;
      case 'requiere_atencion':
        return NivelRelevancia.requiereAtencion;
      default:
        return NivelRelevancia.informativo;
    }
  }

  String get etiqueta {
    switch (this) {
      case NivelRelevancia.urgente:
        return 'Urgente';
      case NivelRelevancia.requiereAtencion:
        return 'Requiere atención';
      case NivelRelevancia.informativo:
        return 'Informativo';
    }
  }
}

/// GET /seguimiento/padre/resumen — una fila por hijo, para elegir a
/// cuál revisar (igual que TarjetasHijos.tsx en la web).
class ResumenHijoSeguimiento {
  final int estudianteId;
  final String nombres;
  final String apellidos;
  final String codigo;
  final int totalObservaciones;
  final int informativos;
  final int requierenAtencion;
  final int urgentes;
  final int noLeidos;
  final DateTime? ultimaObservacion;

  ResumenHijoSeguimiento({
    required this.estudianteId,
    required this.nombres,
    required this.apellidos,
    required this.codigo,
    required this.totalObservaciones,
    required this.informativos,
    required this.requierenAtencion,
    required this.urgentes,
    required this.noLeidos,
    this.ultimaObservacion,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory ResumenHijoSeguimiento.fromJson(Map<String, dynamic> json) => ResumenHijoSeguimiento(
    estudianteId: _int(json['estudiante_id']),
    nombres: json['estudiante_nombres'] ?? '',
    apellidos: json['estudiante_apellidos'] ?? '',
    codigo: json['estudiante_codigo'] ?? '',
    totalObservaciones: _int(json['total_observaciones']),
    informativos: _int(json['informativos']),
    requierenAtencion: _int(json['requieren_atencion']),
    urgentes: _int(json['urgentes']),
    noLeidos: _int(json['no_leidos']),
    ultimaObservacion: json['ultima_observacion'] == null ? null : DateTime.tryParse(json['ultima_observacion']),
  );
}

/// GET /seguimiento/padre/observaciones-hijo — una observación puntual
/// de comportamiento/conducta que un docente registró en clase.
class ObservacionHijo {
  final int id;
  final String codigoObservacion;
  final DateTime fechaOcurrencia;
  final NivelRelevancia nivelRelevancia;
  final String descripcion;
  final DateTime fechaPublicacion;
  final String categoriaNombre;
  final String? categoriaColor;
  final String? categoriaIcono;
  final String? materiaNombre;
  final String docenteNombre;
  final DateTime? fechaLectura;
  final String? comentarioPadre;
  final bool yaLeido;

  ObservacionHijo({
    required this.id,
    required this.codigoObservacion,
    required this.fechaOcurrencia,
    required this.nivelRelevancia,
    required this.descripcion,
    required this.fechaPublicacion,
    required this.categoriaNombre,
    this.categoriaColor,
    this.categoriaIcono,
    this.materiaNombre,
    required this.docenteNombre,
    this.fechaLectura,
    this.comentarioPadre,
    required this.yaLeido,
  });

  ObservacionHijo copyWith({bool? yaLeido, DateTime? fechaLectura, String? comentarioPadre}) => ObservacionHijo(
    id: id,
    codigoObservacion: codigoObservacion,
    fechaOcurrencia: fechaOcurrencia,
    nivelRelevancia: nivelRelevancia,
    descripcion: descripcion,
    fechaPublicacion: fechaPublicacion,
    categoriaNombre: categoriaNombre,
    categoriaColor: categoriaColor,
    categoriaIcono: categoriaIcono,
    materiaNombre: materiaNombre,
    docenteNombre: docenteNombre,
    fechaLectura: fechaLectura ?? this.fechaLectura,
    comentarioPadre: comentarioPadre ?? this.comentarioPadre,
    yaLeido: yaLeido ?? this.yaLeido,
  );

  factory ObservacionHijo.fromJson(Map<String, dynamic> json) => ObservacionHijo(
    id: _int(json['id']),
    codigoObservacion: json['codigo_observacion'] ?? '',
    fechaOcurrencia: DateTime.tryParse(json['fecha_ocurrencia'] ?? '') ?? DateTime.now(),
    nivelRelevancia: NivelRelevanciaX.fromString(json['nivel_relevancia']),
    descripcion: json['descripcion'] ?? '',
    fechaPublicacion: DateTime.tryParse(json['fecha_publicacion'] ?? '') ?? DateTime.now(),
    categoriaNombre: json['categoria_nombre'] ?? '',
    categoriaColor: json['categoria_color'],
    categoriaIcono: json['categoria_icono'],
    materiaNombre: json['materia_nombre'],
    docenteNombre: json['docente_nombre'] ?? '',
    fechaLectura: json['fecha_lectura'] == null ? null : DateTime.tryParse(json['fecha_lectura']),
    comentarioPadre: json['comentario_padre'],
    yaLeido: json['ya_leido'] == true,
  );
}

class ObservacionesHijoResponse {
  final List<ObservacionHijo> observaciones;
  final int total;
  final int noLeidas;

  ObservacionesHijoResponse({required this.observaciones, required this.total, required this.noLeidas});

  factory ObservacionesHijoResponse.fromJson(Map<String, dynamic> json) => ObservacionesHijoResponse(
    observaciones: (json['observaciones'] as List? ?? [])
        .map((e) => ObservacionHijo.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: _int(json['total']),
    noLeidas: _int(json['no_leidas']),
  );
}