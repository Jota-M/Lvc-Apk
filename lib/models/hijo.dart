class Hijo {
  final int estudianteId;
  final String estudianteCodigo;
  final String nombres;
  final String apellidos;
  final String? fotoUrl;
  final String? grado;
  final String? paralelo;
  final String? nivel;
  final int totalMensualidades;
  final int mensualidadesPagadas;
  final int mensualidadesPendientes;

  Hijo({
    required this.estudianteId,
    required this.estudianteCodigo,
    required this.nombres,
    required this.apellidos,
    this.fotoUrl,
    this.grado,
    this.paralelo,
    this.nivel,
    required this.totalMensualidades,
    required this.mensualidadesPagadas,
    required this.mensualidadesPendientes,
  });

  String get nombreCompleto => '$nombres $apellidos';

  factory Hijo.fromJson(Map<String, dynamic> json) => Hijo(
    estudianteId: json['estudiante_id'],
    estudianteCodigo: json['estudiante_codigo'] ?? '',
    nombres: json['nombres'] ?? '',
    apellidos: json['apellidos'] ?? '',
    fotoUrl: json['foto_url'],
    grado: json['grado'],
    paralelo: json['paralelo'],
    nivel: json['nivel'],
    totalMensualidades: int.tryParse('${json['total_mensualidades']}') ?? 0,
    mensualidadesPagadas: int.tryParse('${json['mensualidades_pagadas']}') ?? 0,
    mensualidadesPendientes: int.tryParse('${json['mensualidades_pendientes']}') ?? 0,
  );
}