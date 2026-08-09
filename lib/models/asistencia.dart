import 'package:flutter/material.dart';

/// Estados posibles de un registro de asistencia (colores oficiales
/// tomados de asistenciaTypes.ts / ESTADOS_ASISTENCIA del frontend web).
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

double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

int _toInt(dynamic v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// Fila del resumen de asistencia por materia.
/// GET /estudianted/asistencia → llama a reporte_asistencia_estudiante()
class ReporteAsistenciaMateria {
  final int? asignacionId;
  final String materiaNombre;
  final int totalClases;
  final int presentes;
  final int ausentes;
  final int tardanzas;
  final int justificados;
  final int faltasParciales;
  final double porcentajeAsistencia;

  ReporteAsistenciaMateria({
    this.asignacionId,
    required this.materiaNombre,
    required this.totalClases,
    required this.presentes,
    required this.ausentes,
    required this.tardanzas,
    required this.justificados,
    required this.faltasParciales,
    required this.porcentajeAsistencia,
  });

  factory ReporteAsistenciaMateria.fromJson(Map<String, dynamic> json) => ReporteAsistenciaMateria(
    asignacionId: json['asignacion_id'],
    materiaNombre: json['materia_nombre'] ?? '',
    totalClases: _toInt(json['total_clases']),
    presentes: _toInt(json['presentes']),
    ausentes: _toInt(json['ausentes']),
    tardanzas: _toInt(json['tardanzas']),
    justificados: _toInt(json['justificados']),
    faltasParciales: _toInt(json['faltas_parciales']),
    porcentajeAsistencia: _toDouble(json['porcentaje_asistencia']) ?? 0,
  );
}

/// Fila del historial diario de asistencia.
/// GET /estudianted/asistencia/detalle
class AsistenciaDetalleItem {
  final int id;
  final String fecha;
  final String estado;
  final String? horaMarcacion;
  final String? justificacion;
  final String? observaciones;
  final String materiaNombre;
  final String? materiaColor;
  final String? permisoCodigo;
  final String? permisoMotivo;

  AsistenciaDetalleItem({
    required this.id,
    required this.fecha,
    required this.estado,
    this.horaMarcacion,
    this.justificacion,
    this.observaciones,
    required this.materiaNombre,
    this.materiaColor,
    this.permisoCodigo,
    this.permisoMotivo,
  });

  factory AsistenciaDetalleItem.fromJson(Map<String, dynamic> json) => AsistenciaDetalleItem(
    id: json['id'],
    fecha: json['fecha'] ?? '',
    estado: json['estado'] ?? '',
    horaMarcacion: json['hora_marcacion'],
    justificacion: json['justificacion'],
    observaciones: json['observaciones'],
    materiaNombre: json['materia_nombre'] ?? '',
    materiaColor: json['materia_color'],
    permisoCodigo: json['permiso_codigo'],
    permisoMotivo: json['permiso_motivo'],
  );
}