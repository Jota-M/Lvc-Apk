import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────
// Helpers de parseo (Postgres devuelve NUMERIC como String)
// ─────────────────────────────────────────────────────────────

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// Estados posibles de un registro de asistencia — mismos colores
/// oficiales que ESTADOS_ASISTENCIA en el frontend web / que ya usa
/// el estudiante en app/models/asistencia.dart.
class EstadoAsistenciaInfo {
  final String label;
  final Color color;

  const EstadoAsistenciaInfo(this.label, this.color);

  static const Map<String, EstadoAsistenciaInfo> _mapa = {
    'presente': EstadoAsistenciaInfo('Presente', Color(0xFF16A34A)),
    'ausente': EstadoAsistenciaInfo('Ausente', Color(0xFFDC2626)),
    'tardanza': EstadoAsistenciaInfo('Tardanza', Color(0xFFD97706)),
    'justificado': EstadoAsistenciaInfo('Justificado', Color(0xFF2563EB)),
    'falta_parcial': EstadoAsistenciaInfo('Falta Parcial', Color(0xFF7C3AED)),
  };

  static EstadoAsistenciaInfo of(String? estado) =>
      _mapa[estado] ?? const EstadoAsistenciaInfo('Sin marcar', Color(0xFF9CA3AF));
}

/// Nivel de riesgo por % de asistencia — umbrales calcados de
/// padreAsistenciaTypes.ts (UMBRAL_ASISTENCIA_RIESGO / _CRITICO).
enum NivelAsistencia { excelente, bueno, riesgo, critico }

NivelAsistencia nivelAsistenciaDe(double porcentaje) {
  if (porcentaje >= 90) return NivelAsistencia.excelente;
  if (porcentaje >= 75) return NivelAsistencia.bueno;
  if (porcentaje >= 60) return NivelAsistencia.riesgo;
  return NivelAsistencia.critico;
}

Color colorNivelAsistencia(NivelAsistencia nivel) {
  switch (nivel) {
    case NivelAsistencia.excelente:
      return const Color(0xFF10B981);
    case NivelAsistencia.bueno:
      return const Color(0xFF3B82F6);
    case NivelAsistencia.riesgo:
      return const Color(0xFFF59E0B);
    case NivelAsistencia.critico:
      return const Color(0xFFEF4444);
  }
}

// ─────────────────────────────────────────────────────────────
// RESUMEN — GET /asistencia/reporte?matricula_id=X
// El backend devuelve un array crudo por materia (reporte[]); acá
// se arma el mismo agregado que hace padreAsistenciaService.ts en
// la web (totales generales + por_materia + en_riesgo por materia).
// ─────────────────────────────────────────────────────────────

class ResumenPorMateria {
  final int asignacionId;
  final String materiaNombre;
  final int totalClases;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;
  final int faltasParciales;
  final double porcentajeAsistencia;
  final bool enRiesgo;

  ResumenPorMateria({
    required this.asignacionId,
    required this.materiaNombre,
    required this.totalClases,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
    required this.faltasParciales,
    required this.porcentajeAsistencia,
    required this.enRiesgo,
  });

  factory ResumenPorMateria.fromJson(Map<String, dynamic> json) {
    final pct = _toDouble(json['porcentaje_asistencia']);
    return ResumenPorMateria(
      asignacionId: _toInt(json['asignacion_id']),
      materiaNombre: json['materia_nombre'] ?? '',
      totalClases: _toInt(json['total_clases']),
      presentes: _toInt(json['presentes']),
      ausentes: _toInt(json['ausentes']),
      tardanzas: _toInt(json['tardanzas']),
      justificados: _toInt(json['justificados']),
      faltasParciales: _toInt(json['faltas_parciales']),
      porcentajeAsistencia: pct,
      enRiesgo: pct < 75,
    );
  }
}

class ResumenAsistenciaHijo {
  final int totalClases;
  final int totalPresentes;
  final int totalAusentes;
  final int totalTardanzas;
  final int totalJustificados;
  final int totalFaltasParciales;
  final double porcentajeGlobal;
  final List<ResumenPorMateria> porMateria;

  ResumenAsistenciaHijo({
    required this.totalClases,
    required this.totalPresentes,
    required this.totalAusentes,
    required this.totalTardanzas,
    required this.totalJustificados,
    required this.totalFaltasParciales,
    required this.porcentajeGlobal,
    required this.porMateria,
  });

  /// Arma el resumen a partir del array crudo `data.reporte` que
  /// devuelve GET /asistencia/reporte — mismo cálculo que hace
  /// getResumenAsistencia() en padreAsistenciaService.ts.
  factory ResumenAsistenciaHijo.fromReporte(List<dynamic> reporte) {
    final porMateria = reporte
        .map((e) => ResumenPorMateria.fromJson(e as Map<String, dynamic>))
        .toList();

    final totalClases = porMateria.fold<int>(0, (a, m) => a + m.totalClases);
    final totalPresentes = porMateria.fold<int>(0, (a, m) => a + m.presentes);
    final totalAusentes = porMateria.fold<int>(0, (a, m) => a + m.ausentes);
    final totalTardanzas = porMateria.fold<int>(0, (a, m) => a + m.tardanzas);
    final totalJustificados = porMateria.fold<int>(0, (a, m) => a + m.justificados);
    final totalFaltasParciales = porMateria.fold<int>(0, (a, m) => a + m.faltasParciales);

    final porcentajeGlobal = totalClases > 0
        ? ((totalPresentes + totalTardanzas + totalJustificados) / totalClases) * 100
        : 0.0;

    return ResumenAsistenciaHijo(
      totalClases: totalClases,
      totalPresentes: totalPresentes,
      totalAusentes: totalAusentes,
      totalTardanzas: totalTardanzas,
      totalJustificados: totalJustificados,
      totalFaltasParciales: totalFaltasParciales,
      porcentajeGlobal: porcentajeGlobal,
      porMateria: porMateria,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// HISTORIAL — GET /asistencia?matricula_id=X
// ─────────────────────────────────────────────────────────────

class AsistenciaHijoItem {
  final int id;
  final String fecha;
  final String estado;
  final String? horaMarcacion;
  final String materiaNombre;
  final String? justificacion;
  final String? observaciones;
  final String? permisoCodigo;
  final bool tienePermiso;

  AsistenciaHijoItem({
    required this.id,
    required this.fecha,
    required this.estado,
    this.horaMarcacion,
    required this.materiaNombre,
    this.justificacion,
    this.observaciones,
    this.permisoCodigo,
    required this.tienePermiso,
  });

  factory AsistenciaHijoItem.fromJson(Map<String, dynamic> json) => AsistenciaHijoItem(
    id: _toInt(json['id']),
    fecha: json['fecha'] ?? '',
    estado: json['estado'] ?? '',
    horaMarcacion: json['hora_marcacion'],
    materiaNombre: json['materia_nombre'] ?? '',
    justificacion: json['justificacion'],
    observaciones: json['observaciones'],
    permisoCodigo: json['permiso_codigo'],
    tienePermiso: json['solicitud_permiso_id'] != null,
  );
}

class Paginacion {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  Paginacion({required this.total, required this.page, required this.limit, required this.totalPages});

  factory Paginacion.fromJson(Map<String, dynamic> json) => Paginacion(
    total: _toInt(json['total']),
    page: _toInt(json['page']),
    limit: _toInt(json['limit']),
    totalPages: _toInt(json['totalPages']),
  );

  factory Paginacion.vacia() => Paginacion(total: 0, page: 1, limit: 15, totalPages: 0);
}

class HistorialAsistenciaResponse {
  final List<AsistenciaHijoItem> asistencias;
  final Paginacion paginacion;

  HistorialAsistenciaResponse({required this.asistencias, required this.paginacion});
}

// ─────────────────────────────────────────────────────────────
// PERMISOS — GET/POST/PATCH /asistencia/permisos, /padre/permisos/:id/cancelar
// ─────────────────────────────────────────────────────────────

/// Motivos disponibles — calcados de MOTIVOS_PERMISO en asistenciaTypes.ts.
class MotivoPermiso {
  final String value;
  final String label;
  final String icono;

  const MotivoPermiso(this.value, this.label, this.icono);

  static const List<MotivoPermiso> todos = [
    MotivoPermiso('cita_medica', 'Cita Médica', '🏥'),
    MotivoPermiso('enfermedad', 'Enfermedad', '🤒'),
    MotivoPermiso('viaje_familiar', 'Viaje Familiar', '✈️'),
    MotivoPermiso('tramite_personal', 'Trámite Personal', '📋'),
    MotivoPermiso('emergencia_familiar', 'Emergencia Familiar', '🚨'),
    MotivoPermiso('actividad_deportiva', 'Actividad Deportiva', '⚽'),
    MotivoPermiso('actividad_cultural', 'Actividad Cultural', '🎭'),
    MotivoPermiso('otro', 'Otro', '📝'),
  ];

  static MotivoPermiso? porValue(String? value) {
    if (value == null) return null;
    for (final m in todos) {
      if (m.value == value) return m;
    }
    return null;
  }
}

class EstadoPermisoInfo {
  final String label;
  final Color color;

  const EstadoPermisoInfo(this.label, this.color);

  static const Map<String, EstadoPermisoInfo> _mapa = {
    'pendiente': EstadoPermisoInfo('Pendiente', Color(0xFFD97706)),
    'aprobada': EstadoPermisoInfo('Aprobada', Color(0xFF16A34A)),
    'rechazada': EstadoPermisoInfo('Rechazada', Color(0xFFDC2626)),
    'cancelada': EstadoPermisoInfo('Cancelada', Color(0xFF6B7280)),
  };

  static EstadoPermisoInfo of(String? estado) =>
      _mapa[estado] ?? const EstadoPermisoInfo('—', Color(0xFF9CA3AF));
}

class HistorialPermisoItem {
  final String? estadoAnterior;
  final String estadoNuevo;
  final String? comentario;
  final String? usuarioUsername;
  final String createdAt;

  HistorialPermisoItem({
    this.estadoAnterior,
    required this.estadoNuevo,
    this.comentario,
    this.usuarioUsername,
    required this.createdAt,
  });

  factory HistorialPermisoItem.fromJson(Map<String, dynamic> json) => HistorialPermisoItem(
    estadoAnterior: json['estado_anterior'],
    estadoNuevo: json['estado_nuevo'] ?? '',
    comentario: json['comentario'],
    usuarioUsername: json['usuario_username'],
    createdAt: json['created_at'] ?? '',
  );
}

class SolicitudPermisoHijo {
  final int id;
  final String codigoSolicitud;
  final String fechaAusencia;
  final bool esDiaCompleto;
  final String? horaInicio;
  final String? horaFin;
  final String motivo;
  final String? descripcion;
  final String? archivoAdjuntoUrl;
  final String estado;
  final String? motivoRechazo;
  final String? observacionesRevisor;
  final String? fechaRevision;
  final String? revisadoPorUsername;
  final String createdAt;
  final String? materiaNombre;
  final int? asignacionDocenteId;

  SolicitudPermisoHijo({
    required this.id,
    required this.codigoSolicitud,
    required this.fechaAusencia,
    required this.esDiaCompleto,
    this.horaInicio,
    this.horaFin,
    required this.motivo,
    this.descripcion,
    this.archivoAdjuntoUrl,
    required this.estado,
    this.motivoRechazo,
    this.observacionesRevisor,
    this.fechaRevision,
    this.revisadoPorUsername,
    required this.createdAt,
    this.materiaNombre,
    this.asignacionDocenteId,
  });

  factory SolicitudPermisoHijo.fromJson(Map<String, dynamic> json) => SolicitudPermisoHijo(
    id: _toInt(json['id']),
    codigoSolicitud: json['codigo_solicitud'] ?? '',
    fechaAusencia: json['fecha_ausencia'] ?? '',
    esDiaCompleto: json['es_dia_completo'] == true,
    horaInicio: json['hora_inicio'],
    horaFin: json['hora_fin'],
    motivo: json['motivo'] ?? 'otro',
    descripcion: json['descripcion'],
    archivoAdjuntoUrl: json['archivo_adjunto_url'],
    estado: json['estado'] ?? 'pendiente',
    motivoRechazo: json['motivo_rechazo'],
    observacionesRevisor: json['observaciones_revisor'],
    fechaRevision: json['fecha_revision'],
    revisadoPorUsername: json['revisado_por_username'],
    createdAt: json['created_at'] ?? '',
    materiaNombre: json['materia_nombre'],
    asignacionDocenteId: json['asignacion_docente_id'] == null ? null : _toInt(json['asignacion_docente_id']),
  );
}

class PermisosHijoResponse {
  final List<SolicitudPermisoHijo> solicitudes;
  final Paginacion paginacion;

  PermisosHijoResponse({required this.solicitudes, required this.paginacion});
}

/// Materia programada en un día específico según el horario publicado del hijo.
/// Respuesta de GET /padre/hijos/:estudiante_id/materias-dia?fecha=YYYY-MM-DD.
class MateriaDiaHijo {
  final int asignacionDocenteId;
  final String materiaNombre;
  final String? horaInicio;
  final String? horaFin;
  final String? horariosTexto;
  final String? aula;
  final String? docenteNombre;

  const MateriaDiaHijo({
    required this.asignacionDocenteId,
    required this.materiaNombre,
    this.horaInicio,
    this.horaFin,
    this.horariosTexto,
    this.aula,
    this.docenteNombre,
  });

  String? get rangoHorario {
    if (horaInicio != null &&
        horaInicio!.isNotEmpty &&
        horaFin != null &&
        horaFin!.isNotEmpty) {
      return '$horaInicio – $horaFin';
    }
    if (horariosTexto != null && horariosTexto!.isNotEmpty) {
      return horariosTexto;
    }
    return null;
  }

  factory MateriaDiaHijo.fromJson(Map<String, dynamic> json) => MateriaDiaHijo(
    asignacionDocenteId: _toInt(json['asignacion_docente_id']),
    materiaNombre: (json['materia_nombre'] ?? '').toString().trim(),
    horaInicio: json['hora_inicio']?.toString(),
    horaFin: json['hora_fin']?.toString(),
    horariosTexto: json['horarios_texto']?.toString(),
    aula: json['aula']?.toString(),
    docenteNombre: (json['docente_nombre']?.toString().trim().isEmpty ?? true)
        ? null
        : json['docente_nombre'].toString().trim(),
  );
}

class MateriasDiaResponse {
  final String fecha;
  final int diaSemana;
  final String diaSemanaNombre;
  final bool tieneHorarioPublicado;
  final bool esDomingo;
  final String? mensaje;
  final List<MateriaDiaHijo> materias;

  const MateriasDiaResponse({
    required this.fecha,
    required this.diaSemana,
    required this.diaSemanaNombre,
    required this.tieneHorarioPublicado,
    required this.esDomingo,
    this.mensaje,
    required this.materias,
  });

  bool get sinClases =>
      esDomingo || (tieneHorarioPublicado && materias.isEmpty);

  factory MateriasDiaResponse.fromJson(Map<String, dynamic> json) =>
      MateriasDiaResponse(
        fecha: json['fecha']?.toString() ?? '',
        diaSemana: _toInt(json['dia_semana']),
        diaSemanaNombre: json['dia_semana_nombre']?.toString() ?? '',
        tieneHorarioPublicado: json['tiene_horario_publicado'] == true,
        esDomingo: json['es_domingo'] == true,
        mensaje: json['mensaje']?.toString(),
        materias: (json['materias'] as List? ?? const [])
            .map((e) => MateriaDiaHijo.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Body para POST /asistencia/permisos.
class CrearPermisoDTO {
  final int estudianteId;
  final int? asignacionDocenteId;
  final List<int>? asignacionDocenteIds;
  final String fechaAusencia; // YYYY-MM-DD
  final bool esDiaCompleto;
  final String? horaInicio; // HH:mm
  final String? horaFin;
  final String motivo;
  final String? descripcion;

  CrearPermisoDTO({
    required this.estudianteId,
    this.asignacionDocenteId,
    this.asignacionDocenteIds,
    required this.fechaAusencia,
    required this.esDiaCompleto,
    this.horaInicio,
    this.horaFin,
    required this.motivo,
    this.descripcion,
  });

  Map<String, dynamic> toJson() {
    final tieneMultiples =
        asignacionDocenteIds != null && asignacionDocenteIds!.isNotEmpty;
    return {
      'estudiante_id': estudianteId,
      if (tieneMultiples)
        'asignacion_docente_ids': asignacionDocenteIds
      else if (asignacionDocenteId != null)
        'asignacion_docente_id': asignacionDocenteId,
      'fecha_ausencia': fechaAusencia,
      'es_dia_completo': esDiaCompleto,
      if (!esDiaCompleto && horaInicio != null) 'hora_inicio': horaInicio,
      if (!esDiaCompleto && horaFin != null) 'hora_fin': horaFin,
      'motivo': motivo,
      if (descripcion != null && descripcion!.isNotEmpty)
        'descripcion': descripcion,
    };
  }
}