class EstudiantePerfil {
  final int estudianteId;
  final int? matriculaId;
  final String codigoEstudiante;
  final String nombres;
  final String apellidos;
  final String? fotoUrl;
  final String? gradoNombre;
  final String? paraleloNombre;
  final String? nivelAcademico;

  EstudiantePerfil({
    required this.estudianteId,
    this.matriculaId,
    required this.codigoEstudiante,
    required this.nombres,
    required this.apellidos,
    this.fotoUrl,
    this.gradoNombre,
    this.paraleloNombre,
    this.nivelAcademico,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory EstudiantePerfil.fromJson(Map<String, dynamic> json) => EstudiantePerfil(
    estudianteId: json['estudiante_id'],
    matriculaId: json['matricula_id'],
    codigoEstudiante: json['codigo_estudiante'] ?? '',
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    fotoUrl: json['foto_url'],
    gradoNombre: json['grado_nombre'],
    paraleloNombre: json['paralelo_nombre'],
    nivelAcademico: json['nivel_academico'],
  );
}