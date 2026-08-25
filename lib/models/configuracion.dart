int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? def;
  return def;
}

class RolUsuario {
  final int id;
  final String nombre;
  final String? descripcion;

  RolUsuario({required this.id, required this.nombre, this.descripcion});

  factory RolUsuario.fromJson(Map<String, dynamic> json) => RolUsuario(
    id: _int(json['id']),
    nombre: json['nombre'] ?? '',
    descripcion: json['descripcion'],
  );
}

/// GET /configuracion/perfil — igual para cualquier rol logueado, el
/// backend solo mira req.user.id.
class Perfil {
  final int id;
  final String username;
  final String email;
  final bool activo;
  final bool verificado;
  final DateTime? ultimoAcceso;
  final DateTime createdAt;
  final List<RolUsuario> roles;

  Perfil({
    required this.id,
    required this.username,
    required this.email,
    required this.activo,
    required this.verificado,
    this.ultimoAcceso,
    required this.createdAt,
    required this.roles,
  });

  factory Perfil.fromJson(Map<String, dynamic> json) => Perfil(
    id: _int(json['id']),
    username: json['username'] ?? '',
    email: json['email'] ?? '',
    activo: json['activo'] == true,
    verificado: json['verificado'] == true,
    ultimoAcceso: json['ultimo_acceso'] == null ? null : DateTime.tryParse(json['ultimo_acceso']),
    createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    roles: (json['roles'] as List? ?? [])
        .map((e) => RolUsuario.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

enum TipoDispositivo { movil, tablet, escritorio }

/// GET /configuracion/sesiones. El backend no manda un flag "es la sesión
/// actual" — el criterio (igual que en la web) es asumir que la primera
/// de la lista es la sesión desde la que estás pidiendo el listado.
class Sesion {
  final int id;
  final String ipAddress;
  final String userAgent;
  final String? ubicacion;
  final DateTime expiresAt;
  final DateTime createdAt;
  final bool activa;

  Sesion({
    required this.id,
    required this.ipAddress,
    required this.userAgent,
    this.ubicacion,
    required this.expiresAt,
    required this.createdAt,
    required this.activa,
  });

  TipoDispositivo get tipoDispositivo {
    final ua = userAgent.toLowerCase();
    if (ua.contains('mobile') || ua.contains('android') || ua.contains('iphone')) return TipoDispositivo.movil;
    if (ua.contains('tablet') || ua.contains('ipad')) return TipoDispositivo.tablet;
    return TipoDispositivo.escritorio;
  }

  String get nombreDispositivo {
    switch (tipoDispositivo) {
      case TipoDispositivo.movil:
        return 'Móvil';
      case TipoDispositivo.tablet:
        return 'Tablet';
      case TipoDispositivo.escritorio:
        return 'Escritorio';
    }
  }

  String get nombreNavegador {
    if (userAgent.contains('Edg')) return 'Edge';
    if (userAgent.contains('Chrome')) return 'Chrome';
    if (userAgent.contains('Firefox')) return 'Firefox';
    if (userAgent.contains('Safari')) return 'Safari';
    if (userAgent.contains('Dart') || userAgent.contains('okhttp')) return 'App LVC';
    return 'Navegador';
  }

  factory Sesion.fromJson(Map<String, dynamic> json) => Sesion(
    id: _int(json['id']),
    ipAddress: json['ip_address'] ?? '',
    userAgent: json['user_agent'] ?? '',
    ubicacion: json['ubicacion'],
    expiresAt: DateTime.tryParse(json['expires_at'] ?? '') ?? DateTime.now(),
    createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
    activa: json['activa'] == true,
  );
}

enum ResultadoActividad { exitoso, fallido, pendiente }

extension ResultadoActividadX on ResultadoActividad {
  static ResultadoActividad fromString(String? v) {
    switch (v) {
      case 'fallido':
        return ResultadoActividad.fallido;
      case 'pendiente':
        return ResultadoActividad.pendiente;
      default:
        return ResultadoActividad.exitoso;
    }
  }
}

/// GET /configuracion/actividad — historial de acciones del propio
/// usuario (login, cambios de password, etc.), viene de actividad_log.
class Actividad {
  final int id;
  final String accion;
  final String? modulo;
  final String? tablaAfectada;
  final ResultadoActividad resultado;
  final String? mensaje;
  final String? ipAddress;
  final DateTime createdAt;

  Actividad({
    required this.id,
    required this.accion,
    this.modulo,
    this.tablaAfectada,
    required this.resultado,
    this.mensaje,
    this.ipAddress,
    required this.createdAt,
  });

  factory Actividad.fromJson(Map<String, dynamic> json) => Actividad(
    id: _int(json['id']),
    accion: json['accion'] ?? '',
    modulo: json['modulo'],
    tablaAfectada: json['tabla_afectada'],
    resultado: ResultadoActividadX.fromString(json['resultado']),
    mensaje: json['mensaje'],
    ipAddress: json['ip_address'],
    createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
  );
}

class ActividadPagina {
  final List<Actividad> actividades;
  final int total;
  final int limit;
  final int offset;

  ActividadPagina({required this.actividades, required this.total, required this.limit, required this.offset});

  bool get hayMas => offset + actividades.length < total;

  factory ActividadPagina.fromJson(Map<String, dynamic> json) => ActividadPagina(
    actividades: (json['actividades'] as List? ?? [])
        .map((e) => Actividad.fromJson(e as Map<String, dynamic>))
        .toList(),
    total: _int(json['total']),
    limit: _int(json['limit'], 20),
    offset: _int(json['offset']),
  );
}