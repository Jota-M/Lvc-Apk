class DocentePerfil {
  final int id;
  final String nombres;
  final String apellidos;
  final String? codigo;
  final String email;
  final String? fotoUrl;
  final String? especialidad;

  DocentePerfil({
    required this.id,
    required this.nombres,
    required this.apellidos,
    this.codigo,
    required this.email,
    this.fotoUrl,
    this.especialidad,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory DocentePerfil.fromJson(Map<String, dynamic> json) => DocentePerfil(
    id: json['id'],
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    codigo: json['codigo'],
    email: json['email'] ?? '',
    fotoUrl: json['foto_url'],
    especialidad: json['especialidad'],
  );
}