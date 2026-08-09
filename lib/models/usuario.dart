class Usuario {
  final int id;
  final String username;
  final String email;
  final bool verificado;
  final List<String> roles;

  Usuario({
    required this.id,
    required this.username,
    required this.email,
    required this.verificado,
    this.roles = const [],
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'],
    username: json['username'],
    email: json['email'],
    verificado: json['verificado'] ?? false,
    roles: json['roles'] == null
        ? const []
        : (json['roles'] as List)
        .map((r) => r is String ? r : (r['nombre'] as String))
        .toList(),
  );
}