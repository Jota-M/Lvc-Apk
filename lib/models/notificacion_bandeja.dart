int _int(dynamic v, [int def = 0]) {
  if (v == null) return def;
  if (v is int) return v;
  if (v is double) return v.round();
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.round() ?? def;
  return def;
}

/// Tipos definidos en TIPOS_NOTIFICACION (notificacionTypes.ts).
enum TipoNotificacion { avisoGeneral, pagoVencido, comunicadoGrado, notificacionIndividual }

extension TipoNotificacionX on TipoNotificacion {
  static TipoNotificacion fromString(String? v) {
    switch (v) {
      case 'pago_vencido':
        return TipoNotificacion.pagoVencido;
      case 'comunicado_grado':
        return TipoNotificacion.comunicadoGrado;
      case 'notificacion_individual':
        return TipoNotificacion.notificacionIndividual;
      default:
        return TipoNotificacion.avisoGeneral;
    }
  }
}

enum PrioridadNotificacion { baja, normal, alta, urgente }

extension PrioridadNotificacionX on PrioridadNotificacion {
  static PrioridadNotificacion fromString(String? v) {
    switch (v) {
      case 'baja':
        return PrioridadNotificacion.baja;
      case 'alta':
        return PrioridadNotificacion.alta;
      case 'urgente':
        return PrioridadNotificacion.urgente;
      default:
        return PrioridadNotificacion.normal;
    }
  }
}

/// Un ítem de la bandeja interna del usuario (calca NotificacionBandeja
/// de notificacionTypes.ts — mismo endpoint /notificaciones/mis-notificaciones
/// que usa la web, así que padre/docente/estudiante comparten este modelo).
class NotificacionBandeja {
  final int destinatarioId;
  final bool leido;
  final DateTime? leidoEn;
  final DateTime recibidoEn;
  final int notificacionId;
  final String titulo;
  final String mensaje;
  final TipoNotificacion tipo;
  final PrioridadNotificacion prioridad;
  final String? adjuntoUrl;
  final String? adjuntoNombre;
  final String? fotoUrl;
  final DateTime? enviadaEn;

  NotificacionBandeja({
    required this.destinatarioId,
    required this.leido,
    this.leidoEn,
    required this.recibidoEn,
    required this.notificacionId,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    required this.prioridad,
    this.adjuntoUrl,
    this.adjuntoNombre,
    this.fotoUrl,
    this.enviadaEn,
  });

  NotificacionBandeja copyWith({bool? leido, DateTime? leidoEn}) => NotificacionBandeja(
    destinatarioId: destinatarioId,
    leido: leido ?? this.leido,
    leidoEn: leidoEn ?? this.leidoEn,
    recibidoEn: recibidoEn,
    notificacionId: notificacionId,
    titulo: titulo,
    mensaje: mensaje,
    tipo: tipo,
    prioridad: prioridad,
    adjuntoUrl: adjuntoUrl,
    adjuntoNombre: adjuntoNombre,
    fotoUrl: fotoUrl,
    enviadaEn: enviadaEn,
  );

  factory NotificacionBandeja.fromJson(Map<String, dynamic> json) => NotificacionBandeja(
    destinatarioId: _int(json['destinatario_id']),
    leido: json['leido'] == true,
    leidoEn: json['leido_en'] == null ? null : DateTime.tryParse(json['leido_en']),
    recibidoEn: DateTime.tryParse(json['recibido_en'] ?? '') ?? DateTime.now(),
    notificacionId: _int(json['notificacion_id']),
    titulo: json['titulo'] ?? '',
    mensaje: json['mensaje'] ?? '',
    tipo: TipoNotificacionX.fromString(json['tipo']),
    prioridad: PrioridadNotificacionX.fromString(json['prioridad']),
    adjuntoUrl: json['adjunto_url'],
    adjuntoNombre: json['adjunto_nombre'],
    fotoUrl: json['foto_url'],
    enviadaEn: json['enviada_en'] == null ? null : DateTime.tryParse(json['enviada_en']),
  );
}

class BandejaPagina {
  final List<NotificacionBandeja> notificaciones;
  final int noLeidas;

  BandejaPagina({required this.notificaciones, required this.noLeidas});

  factory BandejaPagina.fromJson(Map<String, dynamic> json) => BandejaPagina(
    notificaciones: (json['notificaciones'] as List? ?? [])
        .map((e) => NotificacionBandeja.fromJson(e as Map<String, dynamic>))
        .toList(),
    noLeidas: _int(json['no_leidas']),
  );
}

/// Detalle completo de un aviso — GET /notificaciones/mis-notificaciones/:id.
/// No trae `recibido_en` (eso es propio de la fila de la bandeja), así que
/// para la fecha se usa `enviada_en`.
class NotificacionDetalle {
  final int destinatarioId;
  final bool leido;
  final DateTime? leidoEn;
  final int notificacionId;
  final String titulo;
  final String mensaje;
  final TipoNotificacion tipo;
  final PrioridadNotificacion prioridad;
  final String? adjuntoUrl;
  final String? adjuntoNombre;
  final String? fotoUrl;
  final DateTime? enviadaEn;

  NotificacionDetalle({
    required this.destinatarioId,
    required this.leido,
    this.leidoEn,
    required this.notificacionId,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    required this.prioridad,
    this.adjuntoUrl,
    this.adjuntoNombre,
    this.fotoUrl,
    this.enviadaEn,
  });

  factory NotificacionDetalle.fromJson(Map<String, dynamic> json) => NotificacionDetalle(
    destinatarioId: _int(json['destinatario_id']),
    leido: json['leido'] == true,
    leidoEn: json['leido_en'] == null ? null : DateTime.tryParse(json['leido_en']),
    notificacionId: _int(json['notificacion_id']),
    titulo: json['titulo'] ?? '',
    mensaje: json['mensaje'] ?? '',
    tipo: TipoNotificacionX.fromString(json['tipo']),
    prioridad: PrioridadNotificacionX.fromString(json['prioridad']),
    adjuntoUrl: json['adjunto_url'],
    adjuntoNombre: json['adjunto_nombre'],
    fotoUrl: json['foto_url'],
    enviadaEn: json['enviada_en'] == null ? null : DateTime.tryParse(json['enviada_en']),
  );
}