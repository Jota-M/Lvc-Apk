// models/horario_docente.dart
//
// Modelos del módulo de horario para docente. Solo lectura — el docente
// nunca edita su propio horario, eso lo arma el admin (ver HorarioGrid en
// la web, que es un componente distinto y compartido con el módulo admin).

int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

/// Mismo mapeo que DIAS_SEMANA en horariotypes.ts (1=lunes .. 6=sábado).
const Map<int, String> diasSemana = {
  1: 'Lunes',
  2: 'Martes',
  3: 'Miércoles',
  4: 'Jueves',
  5: 'Viernes',
  6: 'Sábado',
};

const Map<int, String> diasSemanaCorto = {
  1: 'Lun',
  2: 'Mar',
  3: 'Mié',
  4: 'Jue',
  5: 'Vie',
  6: 'Sáb',
};

/// Una celda del horario del docente — GET /horarios/docente/:docente_id
class CeldaHorario {
  final int id;
  final int diaSemana;
  final int bloqueHorarioId;
  final String bloqueNombre;
  final int bloqueNumero;
  final String horaInicio;
  final String horaFin;
  final int gradoMateriaId;
  final int materiaId;
  final String materiaNombre;
  final String? materiaColor;
  final String? aula;
  final String? observaciones;
  final String? gradoNombre;
  final String? paraleloNombre;
  final String? etiquetaPersonalizada;

  CeldaHorario({
    required this.id,
    required this.diaSemana,
    required this.bloqueHorarioId,
    required this.bloqueNombre,
    required this.bloqueNumero,
    required this.horaInicio,
    required this.horaFin,
    required this.gradoMateriaId,
    required this.materiaId,
    required this.materiaNombre,
    this.materiaColor,
    this.aula,
    this.observaciones,
    this.gradoNombre,
    this.paraleloNombre,
    this.etiquetaPersonalizada,
  });

  String get nombreDia => diasSemana[diaSemana] ?? '';

  String get cursoNombre {
    if (gradoNombre != null && paraleloNombre != null) {
      return '$gradoNombre "$paraleloNombre"';
    }
    return gradoNombre ?? paraleloNombre ?? '';
  }

  factory CeldaHorario.fromJson(Map<String, dynamic> j) => CeldaHorario(
    id: _int(j['id']),
    diaSemana: _int(j['dia_semana']),
    bloqueHorarioId: _int(j['bloque_horario_id']),
    bloqueNombre: j['bloque_nombre'] ?? '',
    bloqueNumero: _int(j['bloque_numero']),
    horaInicio: j['hora_inicio'] ?? '',
    horaFin: j['hora_fin'] ?? '',
    gradoMateriaId: _int(j['grado_materia_id']),
    materiaId: _int(j['materia_id']),
    materiaNombre: j['materia_nombre'] ?? '',
    materiaColor: j['materia_color'],
    aula: j['aula'],
    observaciones: j['observaciones'],
    gradoNombre: j['grado_nombre'],
    paraleloNombre: j['paralelo_nombre'],
    etiquetaPersonalizada: j['etiqueta_personalizada'],
  );
}

/// Un bloque horario único, reconstruido a partir de las celdas —
/// igual que `bloquesUnicos` en useHorarioDocente.tsx.
class BloqueUnico {
  final int id;
  final String nombre;
  final int numero;
  final String horaInicio;
  final String horaFin;

  BloqueUnico({
    required this.id,
    required this.nombre,
    required this.numero,
    required this.horaInicio,
    required this.horaFin,
  });
}

/// Deriva bloques y días únicos a partir de la lista plana de celdas,
/// igual que hace useHorarioDocente.tsx en el frontend.
class HorarioDocenteResumen {
  final List<CeldaHorario> celdas;

  HorarioDocenteResumen(this.celdas);

  List<int> get diasConClases {
    final set = celdas.map((c) => c.diaSemana).toSet().toList()..sort();
    return set;
  }

  List<BloqueUnico> get bloquesUnicos {
    final mapa = <int, BloqueUnico>{};
    for (final c in celdas) {
      mapa.putIfAbsent(
        c.bloqueHorarioId,
            () => BloqueUnico(
          id: c.bloqueHorarioId,
          nombre: c.bloqueNombre,
          numero: c.bloqueNumero,
          horaInicio: c.horaInicio,
          horaFin: c.horaFin,
        ),
      );
    }
    final lista = mapa.values.toList()..sort((a, b) => a.numero.compareTo(b.numero));
    return lista;
  }

  int get totalHoras => celdas.length;

  CeldaHorario? celda(int dia, int bloqueId) {
    for (final c in celdas) {
      if (c.diaSemana == dia && c.bloqueHorarioId == bloqueId) return c;
    }
    return null;
  }
}