double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int? _toIntN(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

int _toInt(dynamic v) => _toIntN(v) ?? 0;

/// Estado calculado por el backend (no viene de una columna, se deriva
/// de fechas y calificación). Ver comentario de EstudianteTareasController.
enum EstadoTarea { pendiente, entregado, atrasado, ausente }

EstadoTarea _parseEstado(String? v) {
  switch (v) {
    case 'entregado':
      return EstadoTarea.entregado;
    case 'atrasado':
      return EstadoTarea.atrasado;
    case 'ausente':
      return EstadoTarea.ausente;
    default:
      return EstadoTarea.pendiente;
  }
}

/// Archivo adjunto dentro de una entrega subida por el estudiante.
class ArchivoEntregaTarea {
  final String url;
  final String? nombre;
  final int? tamano;
  final String? tipo;

  const ArchivoEntregaTarea({
    required this.url,
    this.nombre,
    this.tamano,
    this.tipo,
  });

  bool get esImagen {
    final u = url.toLowerCase();
    final n = (nombre ?? '').toLowerCase();
    final t = (tipo ?? '').toLowerCase();
    return t.startsWith('image/') ||
        u.endsWith('.png') ||
        u.endsWith('.jpg') ||
        u.endsWith('.jpeg') ||
        u.endsWith('.webp') ||
        n.endsWith('.png') ||
        n.endsWith('.jpg') ||
        n.endsWith('.jpeg') ||
        n.endsWith('.webp');
  }

  bool get esPdf {
    final u = url.toLowerCase();
    final n = (nombre ?? '').toLowerCase();
    final t = (tipo ?? '').toLowerCase();
    return t.contains('application/pdf') ||
        u.endsWith('.pdf') ||
        n.endsWith('.pdf');
  }

  factory ArchivoEntregaTarea.fromJson(Map<String, dynamic> j) =>
      ArchivoEntregaTarea(
        url: j['url']?.toString() ?? '',
        nombre: j['nombre']?.toString(),
        tamano: _toIntN(j['tamano']),
        tipo: j['tipo']?.toString(),
      );
}

/// Una tarea/evaluación con su estado de entrega.
/// GET /estudianted/tareas
class TareaEstudiante {
  final int evaluacionId;
  final String evaluacionNombre;
  final String? tipo;
  final String? descripcion;
  final String? instrucciones;
  final String? fotoUrl;
  final String? pdfUrl;
  final String? fechaEvaluacion;
  final String? fechaLimite;
  final double puntajeMaximo;
  final double? pesoEnDimension;
  final String? publicadoEn;

  final String dimensionNombre;
  final String dimensionCodigo;
  final String? dimensionColor;
  final double? porcentajePonderacion;

  final String materiaNombre;
  final String materiaCodigo;
  final String? materiaColor;

  final String periodoNombre;
  final int periodoEvaluacionId;

  final double? puntajeObtenido;
  final bool estaAusente;
  final String? observacionDocente;
  final double? notaSobre100;

  final EstadoTarea estadoCalculado;
  final int? diasRestantes;

  final String? modalidad;
  final int? duracionMinutos;
  final String? fechaHoraInicio;
  final String? fechaHoraFin;
  final int? intentosPermitidos;

  final bool permiteEntregaArchivo;
  final String? entregaArchivoUrl;
  final String? entregaArchivoNombre;
  final int? entregaArchivoTamano;
  final List<ArchivoEntregaTarea> entregaArchivos;
  final String? entregaComentario;
  final String? entregaFecha;

  bool get esVirtual => modalidad == 'virtual' || tipo == 'examen_virtual';

  bool get tieneEntregaArchivo =>
      (entregaArchivoUrl != null && entregaArchivoUrl!.trim().isNotEmpty) ||
      entregaArchivos.isNotEmpty;

  List<ArchivoEntregaTarea> get archivosEntregados {
    if (entregaArchivos.isNotEmpty) return entregaArchivos;
    if (entregaArchivoUrl != null && entregaArchivoUrl!.trim().isNotEmpty) {
      return [
        ArchivoEntregaTarea(
          url: entregaArchivoUrl!,
          nombre: entregaArchivoNombre,
          tamano: entregaArchivoTamano,
        ),
      ];
    }
    return const [];
  }

  TareaEstudiante({
    required this.evaluacionId,
    required this.evaluacionNombre,
    this.tipo,
    this.descripcion,
    this.instrucciones,
    this.fotoUrl,
    this.pdfUrl,
    this.fechaEvaluacion,
    this.fechaLimite,
    required this.puntajeMaximo,
    this.pesoEnDimension,
    this.publicadoEn,
    required this.dimensionNombre,
    required this.dimensionCodigo,
    this.dimensionColor,
    this.porcentajePonderacion,
    required this.materiaNombre,
    required this.materiaCodigo,
    this.materiaColor,
    required this.periodoNombre,
    required this.periodoEvaluacionId,
    this.puntajeObtenido,
    required this.estaAusente,
    this.observacionDocente,
    this.notaSobre100,
    required this.estadoCalculado,
    this.diasRestantes,
    this.modalidad,
    this.duracionMinutos,
    this.fechaHoraInicio,
    this.fechaHoraFin,
    this.intentosPermitidos,
    this.permiteEntregaArchivo = false,
    this.entregaArchivoUrl,
    this.entregaArchivoNombre,
    this.entregaArchivoTamano,
    this.entregaArchivos = const [],
    this.entregaComentario,
    this.entregaFecha,
  });

  factory TareaEstudiante.fromJson(Map<String, dynamic> json) {
    final entregaMap = json['entrega'] is Map<String, dynamic>
        ? json['entrega'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final archivosRaw =
        (entregaMap['archivos'] ??
                json['archivos_entrega'] ??
                json['archivos'])
            as List? ??
        const [];

    return TareaEstudiante(
      evaluacionId: json['evaluacion_id'],
      evaluacionNombre: json['evaluacion_nombre'] ?? '',
      tipo: json['tipo'],
      descripcion: json['descripcion'],
      instrucciones: json['instrucciones'],
      fotoUrl: json['foto_url'],
      pdfUrl: json['pdf_url'],
      fechaEvaluacion: json['fecha_evaluacion'],
      fechaLimite: json['fecha_limite'],
      puntajeMaximo: _toDouble(json['puntaje_maximo']) ?? 0,
      pesoEnDimension: _toDouble(json['peso_en_dimension']),
      publicadoEn: json['publicado_en'],
      dimensionNombre: json['dimension_nombre'] ?? '',
      dimensionCodigo: json['dimension_codigo'] ?? '',
      dimensionColor: json['dimension_color'],
      porcentajePonderacion: _toDouble(json['porcentaje_ponderacion']),
      materiaNombre: json['materia_nombre'] ?? '',
      materiaCodigo: json['materia_codigo'] ?? '',
      materiaColor: json['materia_color'],
      periodoNombre: json['periodo_nombre'] ?? '',
      periodoEvaluacionId: json['periodo_evaluacion_id'],
      puntajeObtenido: _toDouble(json['puntaje_obtenido']),
      estaAusente: json['esta_ausente'] ?? false,
      observacionDocente: json['observacion_docente'],
      notaSobre100: _toDouble(json['nota_sobre_100']),
      estadoCalculado: _parseEstado(json['estado_calculado']),
      diasRestantes: _toIntN(json['dias_restantes']),
      modalidad: json['modalidad'],
      duracionMinutos: _toIntN(json['duracion_minutos']),
      fechaHoraInicio: json['fecha_hora_inicio'],
      fechaHoraFin: json['fecha_hora_fin'],
      intentosPermitidos: _toIntN(json['intentos_permitidos']),
      permiteEntregaArchivo: json['permite_entrega_archivo'] == true ||
          json['permite_entrega_archivo'] == 1,
      entregaArchivoUrl: (entregaMap['archivo_url'] ??
              json['entrega_archivo_url'] ??
              json['archivo_entrega_url'] ??
              json['archivo_url'])
          ?.toString(),
      entregaArchivoNombre: (entregaMap['archivo_nombre'] ??
              json['entrega_archivo_nombre'] ??
              json['archivo_nombre'])
          ?.toString(),
      entregaArchivoTamano: _toIntN(
        entregaMap['archivo_tamano'] ??
            json['entrega_archivo_tamano'] ??
            json['archivo_tamano'],
      ),
      entregaArchivos: archivosRaw
          .whereType<Map<String, dynamic>>()
          .map(ArchivoEntregaTarea.fromJson)
          .where((a) => a.url.trim().isNotEmpty)
          .toList(),
      entregaComentario: (entregaMap['comentario_estudiante'] ??
              entregaMap['comentario'] ??
              json['comentario_estudiante'] ??
              json['entrega_comentario'])
          ?.toString(),
      entregaFecha: (entregaMap['fecha_entrega'] ??
              entregaMap['fecha_envio'] ??
              json['fecha_entrega'] ??
              json['entregado_en'])
          ?.toString(),
    );
  }
}

/// Contadores agregados por estado.
class ResumenTareas {
  final int total;
  final int entregados;
  final int pendientes;
  final int atrasados;
  final int ausentes;

  ResumenTareas({
    required this.total,
    required this.entregados,
    required this.pendientes,
    required this.atrasados,
    required this.ausentes,
  });

  factory ResumenTareas.fromJson(Map<String, dynamic> json) => ResumenTareas(
    total: _toInt(json['total']),
    entregados: _toInt(json['entregados']),
    pendientes: _toInt(json['pendientes']),
    atrasados: _toInt(json['atrasados']),
    ausentes: _toInt(json['ausentes']),
  );

  factory ResumenTareas.vacio() =>
      ResumenTareas(total: 0, entregados: 0, pendientes: 0, atrasados: 0, ausentes: 0);
}

/// Respuesta completa de GET /estudianted/tareas
class TareasResponse {
  final List<TareaEstudiante> tareas;
  final ResumenTareas resumen;

  TareasResponse({required this.tareas, required this.resumen});

  factory TareasResponse.fromJson(Map<String, dynamic> json) => TareasResponse(
    tareas: (json['tareas'] as List? ?? [])
        .map((e) => TareaEstudiante.fromJson(e as Map<String, dynamic>))
        .toList(),
    resumen: json['resumen'] == null
        ? ResumenTareas.vacio()
        : ResumenTareas.fromJson(json['resumen'] as Map<String, dynamic>),
  );
}