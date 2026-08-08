class Usuario {
  final int id;
  final String username;
  final String email;
  final bool verificado;

  Usuario({
    required this.id,
    required this.username,
    required this.email,
    required this.verificado,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'],
    username: json['username'],
    email: json['email'],
    verificado: json['verificado'] ?? false,
  );
}