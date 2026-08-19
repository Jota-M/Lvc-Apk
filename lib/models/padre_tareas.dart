import 'package:flutter/material.dart';
import 'notas_docente.dart' show CodigoDimension, CodigoDimensionX;

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

double? _doubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

double _double(dynamic v, [double def = 0]) => _doubleOrNull(v) ?? def;

// ─────────────────────────────────────────────────────────────
// ESTADO — calcado de ESTADO_TAREA_CONFIG en padreTareasTypes.ts
// ─────────────────────────────────────────────────────────────

enum EstadoTarea { pendiente, entregado, atrasado, ausente }

extension EstadoTareaX on EstadoTarea {
  static EstadoTarea fromString(String? v) {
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

  String get valor {
    switch (this) {
      case EstadoTarea.pendiente:
        return 'pendiente';
      case EstadoTarea.entregado:
        return 'entregado';
      case EstadoTarea.atrasado:
        return 'atrasado';
      case EstadoTarea.ausente:
        return 'ausente';
    }
  }
}

class EstadoTareaConfig {
  final String label;
  final Color color;
  final String icono;

  const EstadoTareaConfig(this.label, this.color, this.icono);
}

const Map<EstadoTarea, EstadoTareaConfig> estadoTareaConfig = {
  EstadoTarea.pendiente: EstadoTareaConfig('Pendiente', Color(0xFFF59E0B), '⏳'),
  EstadoTarea.entregado: EstadoTareaConfig('Entregado', Color(0xFF10B981), '✅'),
  EstadoTarea.atrasado: EstadoTareaConfig('Atrasado', Color(0xFFEF4444), '⚠️'),
  EstadoTarea.ausente: EstadoTareaConfig('Ausente', Color(0xFF8B5CF6), '🚫'),
};

const Map<String, String> tiposEvaluacionLabels = {
  'examen': 'Examen',
  'practica': 'Práctica',
  'tarea': 'Tarea',
  'proyecto': 'Proyecto',
  'participacion': 'Participación',
  'exposicion': 'Exposición',
  'trabajo_grupal': 'Trabajo Grupal',
};

/// Calcado de formatDiasRestantes() en padreTareasTypes.ts.
String formatDiasRestantes(int? dias) {
  if (dias == null) return 'Sin fecha límite';
  if (dias < 0) return '${dias.abs()} día${dias.abs() != 1 ? 's' : ''} de retraso';
  if (dias == 0) return 'Vence hoy';
  if (dias == 1) return 'Vence mañana';
  return '$dias días restantes';
}

/// Calcado de getColorDiasRestantes() en padreTareasTypes.ts.
Color colorDiasRestantes(int? dias, EstadoTarea estado) {
  if (estado == EstadoTarea.entregado || estado == EstadoTarea.ausente) return const Color(0xFF6B7280);
  if (dias == null) return const Color(0xFF6B7280);
  if (dias < 0) return const Color(0xFFEF4444);
  if (dias <= 2) return const Color(0xFFF59E0B);
  return const Color(0xFF10B981);
}

// ─────────────────────────────────────────────────────────────
// LISTADO — GET /notas/tareas/:matricula_id
// ─────────────────────────────────────────────────────────────

class TareaHijo {
  final int evaluacionId;
  final String evaluacionNombre;
  final String? tipo;
  final String? descripcion;
  final String? instrucciones;
  final String? fechaEvaluacion;
  final String? fechaLimite;
  final double puntajeMaximo;
  final double pesoEnDimension;
  final String? publicadoEn;

  final int dimensionId;
  final String dimensionNombre;
  final CodigoDimension? dimensionCodigo;
  final String? dimensionColor;
  final double porcentajePonderacion;

  final String materiaNombre;
  final String materiaCodigo;
  final String? materiaColor;

  final String periodoNombre;
  final int periodoEvaluacionId;
  final int periodoOrden;

  final int? calificacionId;
  final double? puntajeObtenido;
  final bool? estaAusente;
  final String? observacionDocente;
  final String? fechaRegistro;
  final double? notaSobre100;

  final EstadoTarea estadoCalculado;
  final int? diasRestantes;

  TareaHijo({
    required this.evaluacionId,
    required this.evaluacionNombre,
    this.tipo,
    this.descripcion,
    this.instrucciones,
    this.fechaEvaluacion,
    this.fechaLimite,
    required this.puntajeMaximo,
    required this.pesoEnDimension,
    this.publicadoEn,
    required this.dimensionId,
    required this.dimensionNombre,
    this.dimensionCodigo,
    this.dimensionColor,
    required this.porcentajePonderacion,
    required this.materiaNombre,
    required this.materiaCodigo,
    this.materiaColor,
    required this.periodoNombre,
    required this.periodoEvaluacionId,
    required this.periodoOrden,
    this.calificacionId,
    this.puntajeObtenido,
    this.estaAusente,
    this.observacionDocente,
    this.fechaRegistro,
    this.notaSobre100,
    required this.estadoCalculado,
    this.diasRestantes,
  });

  factory TareaHijo.fromJson(Map<String, dynamic> json) => TareaHijo(
    evaluacionId: _int(json['evaluacion_id']),
    evaluacionNombre: json['evaluacion_nombre'] ?? '',
    tipo: json['tipo'],
    descripcion: json['descripcion'],
    instrucciones: json['instrucciones'],
    fechaEvaluacion: json['fecha_evaluacion'],
    fechaLimite: json['fecha_limite'],
    puntajeMaximo: _double(json['puntaje_maximo']),
    pesoEnDimension: _double(json['peso_en_dimension'], 1),
    publicadoEn: json['publicado_en'],
    dimensionId: _int(json['dimension_id']),
    dimensionNombre: json['dimension_nombre'] ?? '',
    dimensionCodigo: CodigoDimensionX.fromString(json['dimension_codigo']),
    dimensionColor: json['dimension_color'],
    porcentajePonderacion: _double(json['porcentaje_ponderacion']),
    materiaNombre: json['materia_nombre'] ?? '',
    materiaCodigo: json['materia_codigo'] ?? '',
    materiaColor: json['materia_color'],
    periodoNombre: json['periodo_nombre'] ?? '',
    periodoEvaluacionId: _int(json['periodo_evaluacion_id']),
    periodoOrden: _int(json['periodo_orden']),
    calificacionId: json['calificacion_id'] == null ? null : _int(json['calificacion_id']),
    puntajeObtenido: _doubleOrNull(json['puntaje_obtenido']),
    estaAusente: json['esta_ausente'],
    observacionDocente: json['observacion_docente'],
    fechaRegistro: json['fecha_registro'],
    notaSobre100: _doubleOrNull(json['nota_sobre_100']),
    estadoCalculado: EstadoTareaX.fromString(json['estado_calculado']),
    diasRestantes: json['dias_restantes'] == null ? null : _int(json['dias_restantes']),
  );
}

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
    total: _int(json['total']),
    entregados: _int(json['entregados']),
    pendientes: _int(json['pendientes']),
    atrasados: _int(json['atrasados']),
    ausentes: _int(json['ausentes']),
  );

  factory ResumenTareas.vacio() => ResumenTareas(total: 0, entregados: 0, pendientes: 0, atrasados: 0, ausentes: 0);
}

class TareasHijoResponse {
  final List<TareaHijo> tareas;
  final ResumenTareas resumen;

  TareasHijoResponse({required this.tareas, required this.resumen});
}

// ─────────────────────────────────────────────────────────────
// DETALLE — GET /notas/evaluaciones/:id + /rubrica
// ─────────────────────────────────────────────────────────────

class CriterioRubrica {
  final int id;
  final String criterio;
  final String? descripcion;
  final String? nivelExcelente;
  final String? nivelBueno;
  final String? nivelBasico;
  final String? nivelInsuficiente;
  final double puntosPosibles;
  final int orden;

  CriterioRubrica({
    required this.id,
    required this.criterio,
    this.descripcion,
    this.nivelExcelente,
    this.nivelBueno,
    this.nivelBasico,
    this.nivelInsuficiente,
    required this.puntosPosibles,
    required this.orden,
  });

  factory CriterioRubrica.fromJson(Map<String, dynamic> json) => CriterioRubrica(
    id: _int(json['id']),
    criterio: json['criterio'] ?? '',
    descripcion: json['descripcion'],
    nivelExcelente: json['nivel_excelente'],
    nivelBueno: json['nivel_bueno'],
    nivelBasico: json['nivel_basico'],
    nivelInsuficiente: json['nivel_insuficiente'],
    puntosPosibles: _double(json['puntos_posibles']),
    orden: _int(json['orden']),
  );
}

class DetalleEvaluacionCompleto {
  final String? fotoUrl;
  final String? pdfUrl;
  final String? pdfNombre;
  final String? instrucciones;
  final String? descripcion;
  final List<CriterioRubrica> rubrica;

  DetalleEvaluacionCompleto({
    this.fotoUrl,
    this.pdfUrl,
    this.pdfNombre,
    this.instrucciones,
    this.descripcion,
    required this.rubrica,
  });

  factory DetalleEvaluacionCompleto.vacio() => DetalleEvaluacionCompleto(rubrica: const []);
}