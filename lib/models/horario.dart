/// Un bloque de la grilla horaria (una celda: hora + materia o recreo).
class BloqueHorario {
  final int diaSemana;
  final int bloqueNumero;
  final String bloqueNombre;
  final String horaInicio;
  final String horaFin;
  final bool esRecreo;
  final int? materiaId;
  final String? materiaNombre;
  final String? materiaColor;
  final String? materiaCodigo;
  final int? docenteId;
  final String? docenteNombres;
  final String? docenteApellidos;
  final String? docenteFoto;
  final String? aula;
  final String? celdaColor;

  BloqueHorario({
    required this.diaSemana,
    required this.bloqueNumero,
    required this.bloqueNombre,
    required this.horaInicio,
    required this.horaFin,
    required this.esRecreo,
    this.materiaId,
    this.materiaNombre,
    this.materiaColor,
    this.materiaCodigo,
    this.docenteId,
    this.docenteNombres,
    this.docenteApellidos,
    this.docenteFoto,
    this.aula,
    this.celdaColor,
  });

  String get docenteNombreCompleto {
    if (docenteNombres == null && docenteApellidos == null) return '';
    return '${docenteNombres ?? ''} ${docenteApellidos ?? ''}'.trim();
  }

  factory BloqueHorario.fromJson(Map<String, dynamic> json) => BloqueHorario(
    diaSemana: json['dia_semana'],
    bloqueNumero: json['bloque_numero'],
    bloqueNombre: json['bloque_nombre'] ?? '',
    horaInicio: json['hora_inicio'] ?? '',
    horaFin: json['hora_fin'] ?? '',
    esRecreo: json['es_recreo'] ?? false,
    materiaId: json['materia_id'],
    materiaNombre: json['materia_nombre'],
    materiaColor: json['materia_color'],
    materiaCodigo: json['materia_codigo'],
    docenteId: json['docente_id'],
    docenteNombres: json['docente_nombres'],
    docenteApellidos: json['docente_apellidos'],
    docenteFoto: json['docente_foto'],
    aula: json['aula'],
    celdaColor: json['celda_color'],
  );
}

/// Un día de la semana con todos sus bloques.
class DiaHorario {
  final int diaNumero;
  final String diaNombre;
  final List<BloqueHorario> bloques;

  DiaHorario({
    required this.diaNumero,
    required this.diaNombre,
    required this.bloques,
  });

  factory DiaHorario.fromJson(Map<String, dynamic> json) => DiaHorario(
    diaNumero: json['dia_numero'],
    diaNombre: json['dia_nombre'] ?? '',
    bloques: (json['bloques'] as List? ?? [])
        .map((e) => BloqueHorario.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// Horario semanal completo del estudiante.
/// GET /estudianted/horario
class HorarioEstudiante {
  final int horarioId;
  final String? nombre;
  final String? publicadoEn;
  final String? observaciones;
  final Map<int, String> dias;
  final List<DiaHorario> grilla;
  final int totalCeldas;

  HorarioEstudiante({
    required this.horarioId,
    this.nombre,
    this.publicadoEn,
    this.observaciones,
    required this.dias,
    required this.grilla,
    required this.totalCeldas,
  });

  factory HorarioEstudiante.fromJson(Map<String, dynamic> json) => HorarioEstudiante(
    horarioId: json['horario_id'],
    nombre: json['nombre'],
    publicadoEn: json['publicado_en'],
    observaciones: json['observaciones'],
    dias: (json['dias'] as Map<String, dynamic>? ?? {})
        .map((k, v) => MapEntry(int.parse(k), v.toString())),
    grilla: (json['grilla'] as List? ?? [])
        .map((e) => DiaHorario.fromJson(e as Map<String, dynamic>))
        .toList(),
    totalCeldas: json['total_celdas'] ?? 0,
  );
}