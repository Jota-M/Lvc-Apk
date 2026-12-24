// lib/models/mis_estudiantes_docente.dart
import '../utils/date_utils.dart';

class DocenteEstudianteItem {
  final int id;
  final String codigo;
  final String? rude;
  final String nombres;
  final String? apellidoPaterno;
  final String? apellidoMaterno;
  final String? apellidos;
  final String? ci;
  final String? fechaNacimiento;
  final String? genero;
  final String? telefono;
  final String? email;
  final String? fotoUrl;
  final bool activo;
  final String? cursosAsignados;
  final int totalMatriculas;

  DocenteEstudianteItem({
    required this.id,
    required this.codigo,
    this.rude,
    required this.nombres,
    this.apellidoPaterno,
    this.apellidoMaterno,
    this.apellidos,
    this.ci,
    this.fechaNacimiento,
    this.genero,
    this.telefono,
    this.email,
    this.fotoUrl,
    required this.activo,
    this.cursosAsignados,
    this.totalMatriculas = 0,
  });

  String get nombreCompleto {
    final ap = apellidos?.trim();
    if (ap != null && ap.isNotEmpty) {
      return '$ap $nombres'.trim();
    }
    final pat = apellidoPaterno?.trim() ?? '';
    final mat = apellidoMaterno?.trim() ?? '';
    final apellidosCombinados = '$pat $mat'.trim();
    if (apellidosCombinados.isNotEmpty) {
      return '$apellidosCombinados $nombres'.trim();
    }
    return nombres;
  }

  String get iniciales {
    final n = nombres.trim().isNotEmpty ? nombres.trim()[0].toUpperCase() : '';
    final p = (apellidoPaterno?.trim().isNotEmpty == true)
        ? apellidoPaterno!.trim()[0].toUpperCase()
        : '';
    return '$n$p';
  }

  String get edadTexto {
    if (fechaNacimiento == null || fechaNacimiento!.isEmpty) return '-';
    final birth = DateTime.tryParse(fechaNacimiento!);
    if (birth == null) return '-';
    final today = DateUtilsBolivia.now();
    int age = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age > 0 ? '$age años' : '-';
  }

  factory DocenteEstudianteItem.fromJson(Map<String, dynamic> json) {
    return DocenteEstudianteItem(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      codigo: json['codigo']?.toString() ?? '',
      rude: json['rude']?.toString(),
      nombres: json['nombres']?.toString() ?? '',
      apellidoPaterno: json['apellido_paterno']?.toString(),
      apellidoMaterno: json['apellido_materno']?.toString(),
      apellidos: json['apellidos']?.toString(),
      ci: json['ci']?.toString(),
      fechaNacimiento: json['fecha_nacimiento']?.toString(),
      genero: json['genero']?.toString(),
      telefono: json['telefono']?.toString(),
      email: json['email']?.toString(),
      fotoUrl: json['foto_url']?.toString(),
      activo: json['activo'] == true || json['activo'] == 1,
      cursosAsignados: json['cursos_asignados']?.toString(),
      totalMatriculas: json['total_matriculas'] is int
          ? json['total_matriculas']
          : int.tryParse('${json['total_matriculas']}') ?? 0,
    );
  }
}

class CursoDocenteFiltro {
  final int gradoId;
  final String gradoNombre;
  final int paraleloId;
  final String paraleloNombre;
  final int? materiaId;
  final String? materiaNombre;
  final int? asignacionId;

  CursoDocenteFiltro({
    required this.gradoId,
    required this.gradoNombre,
    required this.paraleloId,
    required this.paraleloNombre,
    this.materiaId,
    this.materiaNombre,
    this.asignacionId,
  });

  String get key => '$gradoId-$paraleloId';
  String get label => '$gradoNombre "$paraleloNombre"';

  factory CursoDocenteFiltro.fromJson(Map<String, dynamic> json) {
    return CursoDocenteFiltro(
      gradoId: json['grado_id'] is int
          ? json['grado_id']
          : int.tryParse('${json['grado_id']}') ?? 0,
      gradoNombre: json['grado_nombre']?.toString() ?? '',
      paraleloId: json['paralelo_id'] is int
          ? json['paralelo_id']
          : int.tryParse('${json['paralelo_id']}') ?? 0,
      paraleloNombre: json['paralelo_nombre']?.toString() ?? '',
      materiaId: json['materia_id'] == null
          ? null
          : int.tryParse('${json['materia_id']}'),
      materiaNombre: json['materia_nombre']?.toString(),
      asignacionId: json['asignacion_id'] == null
          ? null
          : int.tryParse('${json['asignacion_id']}'),
    );
  }
}

class PaginacionEstudiantes {
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  PaginacionEstudiantes({
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  factory PaginacionEstudiantes.fromJson(Map<String, dynamic> json) {
    return PaginacionEstudiantes(
      total: json['total'] is int
          ? json['total']
          : int.tryParse('${json['total']}') ?? 0,
      page: json['page'] is int
          ? json['page']
          : int.tryParse('${json['page']}') ?? 1,
      limit: json['limit'] is int
          ? json['limit']
          : int.tryParse('${json['limit']}') ?? 12,
      totalPages: json['totalPages'] is int
          ? json['totalPages']
          : int.tryParse('${json['totalPages']}') ?? 1,
    );
  }
}

class MisEstudiantesResponse {
  final int docenteId;
  final String docenteNombre;
  final List<DocenteEstudianteItem> estudiantes;
  final List<CursoDocenteFiltro> cursos;
  final PaginacionEstudiantes paginacion;

  MisEstudiantesResponse({
    required this.docenteId,
    required this.docenteNombre,
    required this.estudiantes,
    required this.cursos,
    required this.paginacion,
  });

  factory MisEstudiantesResponse.fromJson(Map<String, dynamic> json) {
    final docenteMap = json['docente'] as Map<String, dynamic>? ?? {};
    final estudiantesList = (json['estudiantes'] as List<dynamic>? ?? [])
        .map((e) => DocenteEstudianteItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final cursosList = (json['cursos'] as List<dynamic>? ?? [])
        .map((c) => CursoDocenteFiltro.fromJson(c as Map<String, dynamic>))
        .toList();
    final paginacionObj = json['paginacion'] != null
        ? PaginacionEstudiantes.fromJson(
            json['paginacion'] as Map<String, dynamic>)
        : PaginacionEstudiantes(total: 0, page: 1, limit: 12, totalPages: 1);

    return MisEstudiantesResponse(
      docenteId: docenteMap['id'] is int
          ? docenteMap['id']
          : int.tryParse('${docenteMap['id']}') ?? 0,
      docenteNombre: docenteMap['nombre_completo']?.toString() ?? '',
      estudiantes: estudiantesList,
      cursos: cursosList,
      paginacion: paginacionObj,
    );
  }
}

class TutorEstudiante {
  final int id;
  final String nombres;
  final String? apellidoPaterno;
  final String? apellidoMaterno;
  final String? ci;
  final String? telefono;
  final String? celular;
  final String? email;
  final String? parentesco;
  final String? ocupacion;
  final String? lugarTrabajo;
  final bool esTutorPrincipal;
  final bool viveConEstudiante;
  final bool autorizadoRecoger;
  final bool puedeAutorizarSalidas;
  final bool recibeNotificaciones;
  final int prioridadContacto;
  final String? observaciones;

  TutorEstudiante({
    required this.id,
    required this.nombres,
    this.apellidoPaterno,
    this.apellidoMaterno,
    this.ci,
    this.telefono,
    this.celular,
    this.email,
    this.parentesco,
    this.ocupacion,
    this.lugarTrabajo,
    this.esTutorPrincipal = false,
    this.viveConEstudiante = false,
    this.autorizadoRecoger = false,
    this.puedeAutorizarSalidas = false,
    this.recibeNotificaciones = false,
    this.prioridadContacto = 1,
    this.observaciones,
  });

  String get nombreCompleto {
    final pat = apellidoPaterno?.trim() ?? '';
    final mat = apellidoMaterno?.trim() ?? '';
    final apellidos = '$pat $mat'.trim();
    if (apellidos.isNotEmpty) {
      return '$nombres $apellidos'.trim();
    }
    return nombres.trim();
  }

  String get iniciales {
    final n = nombres.trim().isNotEmpty ? nombres.trim()[0].toUpperCase() : '';
    final p = (apellidoPaterno?.trim().isNotEmpty == true)
        ? apellidoPaterno!.trim()[0].toUpperCase()
        : '';
    return '$n$p';
  }

  factory TutorEstudiante.fromJson(Map<String, dynamic> json) {
    return TutorEstudiante(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      nombres: json['nombres']?.toString() ?? '',
      apellidoPaterno: json['apellido_paterno']?.toString(),
      apellidoMaterno: json['apellido_materno']?.toString(),
      ci: json['ci']?.toString(),
      telefono: json['telefono']?.toString(),
      celular: json['celular']?.toString(),
      email: json['email']?.toString(),
      parentesco: json['parentesco']?.toString(),
      ocupacion: json['ocupacion']?.toString(),
      lugarTrabajo: json['lugar_trabajo']?.toString(),
      esTutorPrincipal: json['es_tutor_principal'] == true ||
          json['es_tutor_principal'] == 1,
      viveConEstudiante: json['vive_con_estudiante'] == true ||
          json['vive_con_estudiante'] == 1,
      autorizadoRecoger: json['autorizado_recoger'] == true ||
          json['autorizado_recoger'] == 1,
      puedeAutorizarSalidas: json['puede_autorizar_salidas'] == true ||
          json['puede_autorizar_salidas'] == 1,
      recibeNotificaciones: json['recibe_notificaciones'] == true ||
          json['recibe_notificaciones'] == 1,
      prioridadContacto: json['prioridad_contacto'] is int
          ? json['prioridad_contacto']
          : int.tryParse('${json['prioridad_contacto']}') ?? 1,
      observaciones: json['observaciones']?.toString(),
    );
  }
}

class EstudianteDetalleDocente {
  final int id;
  final String codigo;
  final String? rude;
  final String nombres;
  final String? apellidoPaterno;
  final String? apellidoMaterno;
  final String? apellidos;
  final String? ci;
  final String? fechaNacimiento;
  final String? lugarNacimiento;
  final String? genero;
  final String? direccion;
  final String? zona;
  final String? ciudad;
  final String? telefono;
  final String? email;
  final String? fotoUrl;
  final String? contactoEmergencia;
  final String? telefonoEmergencia;
  final bool tieneDiscapacidad;
  final String? tipoDiscapacidad;
  final String? observaciones;
  final bool activo;
  final int totalMatriculas;
  final List<TutorEstudiante> tutores;

  EstudianteDetalleDocente({
    required this.id,
    required this.codigo,
    this.rude,
    required this.nombres,
    this.apellidoPaterno,
    this.apellidoMaterno,
    this.apellidos,
    this.ci,
    this.fechaNacimiento,
    this.lugarNacimiento,
    this.genero,
    this.direccion,
    this.zona,
    this.ciudad,
    this.telefono,
    this.email,
    this.fotoUrl,
    this.contactoEmergencia,
    this.telefonoEmergencia,
    this.tieneDiscapacidad = false,
    this.tipoDiscapacidad,
    this.observaciones,
    this.activo = true,
    this.totalMatriculas = 0,
    this.tutores = const [],
  });

  String get nombreCompleto {
    final ap = apellidos?.trim();
    if (ap != null && ap.isNotEmpty) {
      return '$nombres $ap'.trim();
    }
    final pat = apellidoPaterno?.trim() ?? '';
    final mat = apellidoMaterno?.trim() ?? '';
    final apellidosCombinados = '$pat $mat'.trim();
    if (apellidosCombinados.isNotEmpty) {
      return '$nombres $apellidosCombinados'.trim();
    }
    return nombres;
  }

  String get iniciales {
    final n = nombres.trim().isNotEmpty ? nombres.trim()[0].toUpperCase() : '';
    final p = (apellidoPaterno?.trim().isNotEmpty == true)
        ? apellidoPaterno!.trim()[0].toUpperCase()
        : '';
    return '$n$p';
  }

  String get edadTexto {
    if (fechaNacimiento == null || fechaNacimiento!.isEmpty) return '-';
    final birth = DateTime.tryParse(fechaNacimiento!);
    if (birth == null) return '-';
    final today = DateUtilsBolivia.now();
    int age = today.year - birth.year;
    if (today.month < birth.month ||
        (today.month == birth.month && today.day < birth.day)) {
      age--;
    }
    return age > 0 ? '$age años' : '-';
  }

  factory EstudianteDetalleDocente.fromJson(Map<String, dynamic> json) {
    final tutoresList = (json['tutores'] as List<dynamic>? ?? [])
        .map((t) => TutorEstudiante.fromJson(t as Map<String, dynamic>))
        .toList();

    return EstudianteDetalleDocente(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 0,
      codigo: json['codigo']?.toString() ?? '',
      rude: json['rude']?.toString(),
      nombres: json['nombres']?.toString() ?? '',
      apellidoPaterno: json['apellido_paterno']?.toString(),
      apellidoMaterno: json['apellido_materno']?.toString(),
      apellidos: json['apellidos']?.toString(),
      ci: json['ci']?.toString(),
      fechaNacimiento: json['fecha_nacimiento']?.toString(),
      lugarNacimiento: json['lugar_nacimiento']?.toString(),
      genero: json['genero']?.toString(),
      direccion: json['direccion']?.toString(),
      zona: json['zona']?.toString(),
      ciudad: json['ciudad']?.toString(),
      telefono: json['telefono']?.toString(),
      email: json['email']?.toString(),
      fotoUrl: json['foto_url']?.toString(),
      contactoEmergencia: json['contacto_emergencia']?.toString(),
      telefonoEmergencia: json['telefono_emergencia']?.toString(),
      tieneDiscapacidad: json['tiene_discapacidad'] == true ||
          json['tiene_discapacidad'] == 1,
      tipoDiscapacidad: json['tipo_discapacidad']?.toString(),
      observaciones: json['observaciones']?.toString(),
      activo: json['activo'] == true || json['activo'] == 1,
      totalMatriculas: json['total_matriculas'] is int
          ? json['total_matriculas']
          : int.tryParse('${json['total_matriculas']}') ?? 0,
      tutores: tutoresList,
    );
  }
}
