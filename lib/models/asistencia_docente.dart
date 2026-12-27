// models/asistencia_docente.dart
//
// Modelos del módulo de asistencia para docente. Reflejan 1:1 el contrato
// que ya usa el dashboard web (src/types/asistenciaTypes.ts +
// src/services/asistenciaService.ts) para que ambos frontends hablen
// exactamente el mismo idioma con el backend.

// ─── Parseo seguro de números ───────────────────────────────────────────
// El backend usa Postgres + node-postgres (pg). Los resultados de COUNT()
// (bigint) y las columnas NUMERIC (porcentajes/promedios) llegan del driver
// como String, no como number — en JS/TS esto pasa desapercibido porque el
// lenguaje coacciona el tipo, pero Dart es estricto y revienta con
// "type 'String' is not a subtype of type 'int'" si se castea directo.
// Estos helpers aceptan int, double o String indistintamente.
int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

double _double(dynamic v, [double def = 0]) {
  if (v == null) return def;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? def;
  return def;
}

/// Estados posibles de un registro de asistencia.
enum EstadoAsistencia { presente, ausente, tardanza, justificado, faltaParcial }

extension EstadoAsistenciaX on EstadoAsistencia {
  String get valor {
    switch (this) {
      case EstadoAsistencia.presente:
        return 'presente';
      case EstadoAsistencia.ausente:
        return 'ausente';
      case EstadoAsistencia.tardanza:
        return 'tardanza';
      case EstadoAsistencia.justificado:
        return 'justificado';
      case EstadoAsistencia.faltaParcial:
        return 'falta_parcial';
    }
  }

  String get labelCorto {
    switch (this) {
      case EstadoAsistencia.presente:
        return 'P';
      case EstadoAsistencia.ausente:
        return 'A';
      case EstadoAsistencia.tardanza:
        return 'T';
      case EstadoAsistencia.justificado:
        return 'J';
      case EstadoAsistencia.faltaParcial:
        return 'FP';
    }
  }

  String get label {
    switch (this) {
      case EstadoAsistencia.presente:
        return 'Presente';
      case EstadoAsistencia.ausente:
        return 'Ausente';
      case EstadoAsistencia.tardanza:
        return 'Tardanza';
      case EstadoAsistencia.justificado:
        return 'Justificado';
      case EstadoAsistencia.faltaParcial:
        return 'Falta parcial';
    }
  }

  static EstadoAsistencia? fromString(String? v) {
    switch (v) {
      case 'presente':
        return EstadoAsistencia.presente;
      case 'ausente':
        return EstadoAsistencia.ausente;
      case 'tardanza':
        return EstadoAsistencia.tardanza;
      case 'justificado':
        return EstadoAsistencia.justificado;
      case 'falta_parcial':
        return EstadoAsistencia.faltaParcial;
      default:
        return null;
    }
  }
}

/// Estados de una solicitud de permiso.
enum EstadoPermiso { pendiente, aprobada, rechazada, cancelada }

extension EstadoPermisoX on EstadoPermiso {
  String get valor => toString().split('.').last == 'pendiente'
      ? 'pendiente'
      : toString().split('.').last == 'aprobada'
      ? 'aprobada'
      : toString().split('.').last == 'rechazada'
      ? 'rechazada'
      : 'cancelada';
}

/// Item devuelto por GET /asistencia/mis-asignaciones
/// Una fila por asignación docente, con el resumen del día ya calculado.
class AsignacionDocente {
  final int asignacionId;
  final bool esTitular;
  final int materiaId;
  final String materiaNombre;
  final String materiaCodigo;
  final String? materiaColor;
  final int gradoId;
  final String gradoNombre;
  final String nivelNombre;
  final int gradoMateriaId;
  final int paraleloId;
  final String paraleloNombre;
  final String? aula;
  final String turnoNombre;
  final int periodoAcademicoId;
  final int periodoEvaluacionId;
  final String periodoNombre;
  final int totalEstudiantes;
  final int totalMarcados;
  final int totalPendientes;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;
  final int faltasParciales;
  final bool asistenciaCompleta;
  final bool? tieneClaseHoy;
  final String? horariosDia;
  final String? aulaDia;
  final String? diasTexto;

  AsignacionDocente({
    required this.asignacionId,
    required this.esTitular,
    required this.materiaId,
    required this.materiaNombre,
    required this.materiaCodigo,
    this.materiaColor,
    required this.gradoId,
    required this.gradoNombre,
    required this.nivelNombre,
    required this.gradoMateriaId,
    required this.paraleloId,
    required this.paraleloNombre,
    this.aula,
    required this.turnoNombre,
    required this.periodoAcademicoId,
    required this.periodoEvaluacionId,
    required this.periodoNombre,
    required this.totalEstudiantes,
    required this.totalMarcados,
    required this.totalPendientes,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
    required this.faltasParciales,
    required this.asistenciaCompleta,
    this.tieneClaseHoy,
    this.horariosDia,
    this.aulaDia,
    this.diasTexto,
  });

  double get porcentajeMarcado =>
      totalEstudiantes == 0 ? 0 : (totalMarcados / totalEstudiantes) * 100;

  factory AsignacionDocente.fromJson(Map<String, dynamic> j) => AsignacionDocente(
    asignacionId: _int(j['asignacion_id']),
    esTitular: j['es_titular'] ?? false,
    materiaId: _int(j['materia_id']),
    materiaNombre: j['materia_nombre'] ?? '',
    materiaCodigo: j['materia_codigo'] ?? '',
    materiaColor: j['materia_color'],
    gradoId: _int(j['grado_id']),
    gradoNombre: j['grado_nombre'] ?? '',
    nivelNombre: j['nivel_nombre'] ?? '',
    gradoMateriaId: _int(j['grado_materia_id']),
    paraleloId: _int(j['paralelo_id']),
    paraleloNombre: j['paralelo_nombre'] ?? '',
    aula: j['aula'],
    turnoNombre: j['turno_nombre'] ?? '',
    periodoAcademicoId: _int(j['periodo_academico_id']),
    periodoEvaluacionId: _int(j['periodo_evaluacion_id']),
    periodoNombre: j['periodo_nombre'] ?? '',
    totalEstudiantes: _int(j['total_estudiantes']),
    totalMarcados: _int(j['total_marcados']),
    totalPendientes: _int(j['total_pendientes']),
    presentes: _int(j['presentes']),
    ausentes: _int(j['ausentes']),
    tardanzas: _int(j['tardanzas']),
    justificados: _int(j['justificados']),
    faltasParciales: _int(j['faltas_parciales']),
    asistenciaCompleta: j['asistencia_completa'] ?? false,
    tieneClaseHoy: j['tiene_clase_hoy'] is bool
        ? j['tiene_clase_hoy'] as bool
        : null,
    horariosDia: j['horarios_dia'] as String?,
    aulaDia: j['aula_dia'] as String?,
    diasTexto: j['dias_texto'] as String?,
  );
}

/// Item de GET /asistencia/lista-dia — puede no tener asistencia marcada aún.
class EstudianteDia {
  final int? id;
  final EstadoAsistencia? estado;
  final String? horaMarcacion;
  final String? observaciones;
  final int? solicitudPermisoId;
  final String? justificacion;
  final bool tienePermisoAprobado;
  final int? permisoId;
  final String? permisoCodigo;
  final String? permisoMotivo;
  final bool permisoEsDiaCompleto;
  final String? permisoHoraInicio;
  final String? permisoHoraFin;
  final String? permisoDescripcion;
  final int matriculaId;
  final int estudianteId;
  final String estudianteCodigo;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String? estudianteFoto;

  EstudianteDia({
    this.id,
    this.estado,
    this.horaMarcacion,
    this.observaciones,
    this.solicitudPermisoId,
    this.justificacion,
    this.tienePermisoAprobado = false,
    this.permisoId,
    this.permisoCodigo,
    this.permisoMotivo,
    this.permisoEsDiaCompleto = true,
    this.permisoHoraInicio,
    this.permisoHoraFin,
    this.permisoDescripcion,
    required this.matriculaId,
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    this.estudianteFoto,
  });

  String get nombreCompleto => '$estudianteApellidos, $estudianteNombres';
  String get iniciales =>
      '${estudianteNombres.isNotEmpty ? estudianteNombres[0] : ''}${estudianteApellidos.isNotEmpty ? estudianteApellidos[0] : ''}';

  factory EstudianteDia.fromJson(Map<String, dynamic> j) => EstudianteDia(
    id: j['id'] == null ? null : _int(j['id']),
    estado: EstadoAsistenciaX.fromString(j['estado']),
    horaMarcacion: j['hora_marcacion'],
    observaciones: j['observaciones'],
    solicitudPermisoId: j['solicitud_permiso_id'] == null ? null : _int(j['solicitud_permiso_id']),
    justificacion: j['justificacion'],
    tienePermisoAprobado: j['tiene_permiso_aprobado'] == true ||
        j['permiso_id'] != null ||
        j['solicitud_permiso_id'] != null,
    permisoId: j['permiso_id'] == null ? null : _int(j['permiso_id']),
    permisoCodigo: j['permiso_codigo'],
    permisoMotivo: j['permiso_motivo'],
    permisoEsDiaCompleto: j['permiso_es_dia_completo'] ?? true,
    permisoHoraInicio: j['permiso_hora_inicio'],
    permisoHoraFin: j['permiso_hora_fin'],
    permisoDescripcion: j['permiso_descripcion'],
    matriculaId: _int(j['matricula_id']),
    estudianteId: _int(j['estudiante_id']),
    estudianteCodigo: j['estudiante_codigo'] ?? '',
    estudianteNombres: j['estudiante_nombres'] ?? '',
    estudianteApellidos: j['estudiante_apellidos'] ?? '',
    estudianteFoto: j['estudiante_foto'],
  );
}

/// Respuesta completa de GET /asistencia/lista-dia
class ListaDiaResponse {
  final List<EstudianteDia> lista;
  final int total;
  final int yaMarcados;
  final int pendientes;
  final bool? tieneClaseProgramada;
  final String? mensajeHorario;
  final List<String> diasPermitidos;
  final String? horariosDia;
  final String? aulaDia;

  ListaDiaResponse({
    required this.lista,
    required this.total,
    required this.yaMarcados,
    required this.pendientes,
    this.tieneClaseProgramada,
    this.mensajeHorario,
    this.diasPermitidos = const [],
    this.horariosDia,
    this.aulaDia,
  });

  factory ListaDiaResponse.fromJson(Map<String, dynamic> j) => ListaDiaResponse(
    lista: (j['lista'] as List).map((e) => EstudianteDia.fromJson(e)).toList(),
    total: _int(j['total']),
    yaMarcados: _int(j['ya_marcados']),
    pendientes: _int(j['pendientes']),
    tieneClaseProgramada: j['tiene_clase_programada'] is bool
        ? j['tiene_clase_programada'] as bool
        : null,
    mensajeHorario: j['mensaje_horario'] as String?,
    diasPermitidos: (j['dias_permitidos'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const [],
    horariosDia: j['horarios_dia'] as String?,
    aulaDia: j['aula_dia'] as String?,
  );
}

/// Item que se envía en POST /asistencia/masivo
class RegistroMasivoItem {
  final int matriculaId;
  final EstadoAsistencia estado;
  final int? solicitudPermisoId;
  final String? justificacion;
  final String? observaciones;

  RegistroMasivoItem({
    required this.matriculaId,
    required this.estado,
    this.solicitudPermisoId,
    this.justificacion,
    this.observaciones,
  });

  Map<String, dynamic> toJson() => {
    'matricula_id': matriculaId,
    'estado': estado.valor,
    if (solicitudPermisoId != null) 'solicitud_permiso_id': solicitudPermisoId,
    if (justificacion != null) 'justificacion': justificacion,
    if (observaciones != null) 'observaciones': observaciones,
  };
}

/// Normaliza una fecha devuelta por el backend (ej. "2026-12-21T00:00:00.000Z")
/// a "YYYY-MM-DD" sin desplazarla por zona horaria.
String normalizarFechaIso(String raw) {
  final match = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(raw.trim());
  if (match != null) return match.group(1)!;
  return raw.length >= 10 ? raw.substring(0, 10) : raw;
}

/// Un registro histórico de asistencia (GET /asistencia?matricula_id=...)
class AsistenciaRegistro {
  final int id;
  final int matriculaId;
  final int asignacionDocenteId;
  final String fecha;
  final EstadoAsistencia estado;
  final int? solicitudPermisoId;
  final String? justificacion;
  final String horaMarcacion;
  final String? observaciones;

  AsistenciaRegistro({
    required this.id,
    required this.matriculaId,
    required this.asignacionDocenteId,
    required this.fecha,
    required this.estado,
    this.solicitudPermisoId,
    this.justificacion,
    required this.horaMarcacion,
    this.observaciones,
  });

  factory AsistenciaRegistro.fromJson(Map<String, dynamic> j) => AsistenciaRegistro(
    id: _int(j['id']),
    matriculaId: _int(j['matricula_id']),
    asignacionDocenteId: _int(j['asignacion_docente_id']),
    fecha: j['fecha'] ?? '',
    estado: EstadoAsistenciaX.fromString(j['estado']) ?? EstadoAsistencia.presente,
    solicitudPermisoId: j['solicitud_permiso_id'] == null
        ? null
        : _int(j['solicitud_permiso_id']),
    justificacion: j['justificacion'],
    horaMarcacion: j['hora_marcacion'] ?? '',
    observaciones: j['observaciones'],
  );
}

/// Fila de GET /asistencia/reporte-clase — un estudiante con sus totales.
class EstudianteReporteClase {
  final int matriculaId;
  final int estudianteId;
  final String estudianteCodigo;
  final String estudianteNombres;
  final String estudianteApellidos;
  final String? estudianteFoto;
  final int totalClases;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;
  final int faltasParciales;
  final double porcentajeAsistencia;

  EstudianteReporteClase({
    required this.matriculaId,
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.estudianteNombres,
    required this.estudianteApellidos,
    this.estudianteFoto,
    required this.totalClases,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
    required this.faltasParciales,
    required this.porcentajeAsistencia,
  });

  String get nombreCompleto => '$estudianteApellidos, $estudianteNombres';

  factory EstudianteReporteClase.fromJson(Map<String, dynamic> j) => EstudianteReporteClase(
    matriculaId: _int(j['matricula_id']),
    estudianteId: _int(j['estudiante_id']),
    estudianteCodigo: j['estudiante_codigo'] ?? '',
    estudianteNombres: j['estudiante_nombres'] ?? '',
    estudianteApellidos: j['estudiante_apellidos'] ?? '',
    estudianteFoto: j['estudiante_foto'],
    totalClases: _int(j['total_clases']),
    presentes: _int(j['presentes']),
    ausentes: _int(j['ausentes']),
    tardanzas: _int(j['tardanzas']),
    justificados: _int(j['justificados']),
    faltasParciales: _int(j['faltas_parciales']),
    porcentajeAsistencia: _double(j['porcentaje_asistencia']),
  );
}

/// Totales agregados de GET /asistencia/reporte-clase
class ResumenClase {
  final int totalDiasRegistrados;
  final int totalEstudiantes;
  final int totalRegistros;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;
  final int faltasParciales;
  final double promedioAsistencia;
  final int estudiantesCriticos;

  ResumenClase({
    required this.totalDiasRegistrados,
    required this.totalEstudiantes,
    required this.totalRegistros,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
    required this.faltasParciales,
    required this.promedioAsistencia,
    required this.estudiantesCriticos,
  });

  factory ResumenClase.fromJson(Map<String, dynamic> j) => ResumenClase(
    totalDiasRegistrados: _int(j['total_dias_registrados']),
    totalEstudiantes: _int(j['total_estudiantes']),
    totalRegistros: _int(j['total_registros']),
    presentes: _int(j['presentes']),
    ausentes: _int(j['ausentes']),
    tardanzas: _int(j['tardanzas']),
    justificados: _int(j['justificados']),
    faltasParciales: _int(j['faltas_parciales']),
    promedioAsistencia: _double(j['promedio_asistencia']),
    estudiantesCriticos: _int(j['estudiantes_criticos']),
  );
}

class ReporteClase {
  final ResumenClase resumen;
  final List<EstudianteReporteClase> estudiantes;

  ReporteClase({required this.resumen, required this.estudiantes});

  factory ReporteClase.fromJson(Map<String, dynamic> j) => ReporteClase(
    resumen: ResumenClase.fromJson(j['resumen']),
    estudiantes: (j['estudiantes'] as List)
        .map((e) => EstudianteReporteClase.fromJson(e))
        .toList(),
  );
}

/// Solicitud de permiso (pestaña Permisos del detalle de asistencia).
class SolicitudPermiso {
  final int id;
  final String codigoSolicitud;
  final int estudianteId;
  final int? asignacionDocenteId;
  final String? materiaNombre;
  final String fechaAusencia;
  final bool esDiaCompleto;
  final String? horaInicio;
  final String? horaFin;
  final String motivo;
  final String? descripcion;
  final String? archivoAdjuntoUrl;
  final EstadoPermiso estado;
  final String? estudianteNombres;
  final String? estudianteApellidos;
  final String? estudianteCodigo;
  final String? padreNombres;
  final String? padreApellidos;
  final String? padreTelefono;

  SolicitudPermiso({
    required this.id,
    required this.codigoSolicitud,
    required this.estudianteId,
    this.asignacionDocenteId,
    this.materiaNombre,
    required this.fechaAusencia,
    required this.esDiaCompleto,
    this.horaInicio,
    this.horaFin,
    required this.motivo,
    this.descripcion,
    this.archivoAdjuntoUrl,
    required this.estado,
    this.estudianteNombres,
    this.estudianteApellidos,
    this.estudianteCodigo,
    this.padreNombres,
    this.padreApellidos,
    this.padreTelefono,
  });

  String get nombreEstudiante => '${estudianteApellidos ?? ''}, ${estudianteNombres ?? ''}';

  String? get nombrePadre {
    final full = '${padreNombres ?? ''} ${padreApellidos ?? ''}'.trim();
    return full.isEmpty ? null : full;
  }

  factory SolicitudPermiso.fromJson(Map<String, dynamic> j) => SolicitudPermiso(
    id: _int(j['id']),
    codigoSolicitud: j['codigo_solicitud'] ?? '',
    estudianteId: _int(j['estudiante_id']),
    asignacionDocenteId: j['asignacion_docente_id'] == null
        ? null
        : _int(j['asignacion_docente_id']),
    materiaNombre: j['materia_nombre'],
    fechaAusencia: j['fecha_ausencia'] ?? '',
    esDiaCompleto: j['es_dia_completo'] ?? true,
    horaInicio: j['hora_inicio'],
    horaFin: j['hora_fin'],
    motivo: j['motivo'] ?? 'otro',
    descripcion: j['descripcion'],
    archivoAdjuntoUrl: j['archivo_adjunto_url'],
    estado: _estadoPermisoFromString(j['estado']),
    estudianteNombres: j['estudiante_nombres'],
    estudianteApellidos: j['estudiante_apellidos'],
    estudianteCodigo: j['estudiante_codigo'],
    padreNombres: j['padre_nombres'],
    padreApellidos: j['padre_apellidos'],
    padreTelefono: j['padre_telefono'],
  );
}

EstadoPermiso _estadoPermisoFromString(String? v) {
  switch (v) {
    case 'aprobada':
      return EstadoPermiso.aprobada;
    case 'rechazada':
      return EstadoPermiso.rechazada;
    case 'cancelada':
      return EstadoPermiso.cancelada;
    default:
      return EstadoPermiso.pendiente;
  }
}

/// Catálogo de motivos de permiso — mismo set que MOTIVOS_PERMISO en la web.
const Map<String, String> motivosPermiso = {
  'cita_medica': '🏥 Cita médica',
  'enfermedad': '🤒 Enfermedad',
  'viaje_familiar': '✈️ Viaje familiar',
  'tramite_personal': '📋 Trámite personal',
  'emergencia_familiar': '🚨 Emergencia familiar',
  'actividad_deportiva': '⚽ Actividad deportiva',
  'actividad_cultural': '🎭 Actividad cultural',
  'otro': '📝 Otro',
};